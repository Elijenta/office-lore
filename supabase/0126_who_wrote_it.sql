-- =================================================================
-- 0126 — 🕵️ Who Wrote It?  een 🌟 group challenge (dagelijks, uit dezelfde pot als Nickname of the Day en Would You Rather)
--
-- Op de dagen dat Who Wrote It? als Group Challenge getrokken wordt, staat het spel onder het kaartje van de dag. Iedereen speelt mee:
--   1. ANTWOORDEN  iemand trekt de vraag, iedereen stuurt anoniem een antwoord in (niemand ziet van wie, ook niet na het insturen)
--   2. RADEN       zodra iedereen geantwoord heeft (of een deelnemer het raden start) raadt iedereen wie welk antwoord schreef
--                  (je raadt enkel de antwoorden van de anderen, je eigen antwoord ken je)
--   3. KLAAR       wanneer iedereen geraden heeft staan alle schrijvers en gokken open
-- Meedoen = antwoorden: dat telt als deelname aan de Group Challenge (de gewone deelnamebeloning, zoals bij Would You Rather; er is geen winnaar).
-- XP: 10 per juiste gok (Lore-XP, in de XP-lijst zichtbaar als 'Who Wrote It?').
--
-- De server beslist alles: wie de schrijver is zit in een aparte tabel (wwi_authors) die je pas kan lezen nadat je zelf geraden hebt
-- (of als het antwoord van jou is, of als de ronde klaar is). Antwoorden en gokken schrijf je enkel via de functies onderaan.
--
-- Regels: een ronde starten kan enkel op een dag dat de Group Challenge Who Wrote It? is, één ronde per challenge (een vervallen ronde telt niet mee),
-- en maximaal één actieve ronde tegelijk. Je antwoord telt als deelname zolang de challenge van die dag loopt.
-- Een ronde zonder 3 antwoorden na 48 uur vervalt; met minstens 3 antwoorden gaat ze dan vanzelf over naar het raden; het raden sluit na 72 uur.
--
-- Vereist 0015 (is_app_member / app_memberships), 0003 (xp_cleanup_by_source) en 0051 + 0112 + 0119 (Group Challenge).
-- Raakt twee bestaande functies van de Group Challenge aan (_group_payload en _finalize_group_round): die staan hieronder, met één extra tak voor Who Wrote It?.
-- Additief + idempotent: mag opnieuw gedraaid worden (ook als je een eerdere versie van dit bestand al uitvoerde).
-- Draai je later 0112 of 0119 opnieuw, voer dit bestand dan ook weer uit.
-- =================================================================

-- ---- de vragen ------------------------------------------------------------------------------------------------
create table if not exists public.wwi_questions (
  text text primary key check (char_length(text) between 5 and 200)
);

insert into public.wwi_questions (text) values
  ('Wat is het vreemdste dat je ooit in je zak hebt teruggevonden?'),
  ('Wat zou jouw superkracht zijn, maar dan met een heel nutteloze bijwerking?'),
  ('Welk dier zou de slechtste kantoorcollega zijn, en waarom?'),
  ('Wat bestel je aan de bar als je de barman écht in verwarring wil brengen?'),
  ('Als jouw leven een film was, wat zou de titel zijn?'),
  ('Wat is de slechtste smoes die je ooit gebruikt hebt om ergens niet naartoe te moeten?'),
  ('Beschrijf jouw perfecte vrijdagavond in één zin.'),
  ('Wat zou er (met een knipoog) op jouw grafsteen moeten staan?'),
  ('Welk geheim talent heb jij dat bijna niemand kent?'),
  ('Wat is het eerste dat je koopt als je een miljoen wint, en het mag absoluut niet verstandig zijn?'),
  ('Welke nutteloze uitvinding zou jij patenteren?'),
  ('Wat is jouw gevaarlijkste gewoonte aan de koffiemachine?'),
  ('Welke bijnaam zou je jezelf geven als je mocht kiezen?'),
  ('Wat zou jij doen als je één dag onzichtbaar was?'),
  ('Wat is het stomste waarover jij ooit ruzie hebt gemaakt?'),
  ('Welk liedje speelt er als jij een kamer binnenwandelt?'),
  ('Wat zou jouw reclameslogan zijn?'),
  ('Welk wereldrecord zou jij kunnen breken met een beetje oefening?'),
  ('Wat is de domste manier waarop jij jezelf ooit hebt bezeerd?'),
  ('Welke ene regel zou jij invoeren op kantoor?'),
  ('Wat doe je als je zeker weet dat niemand kijkt?'),
  ('Als jij een biertje was, wat voor biertje zou je zijn en hoe zou je smaken?'),
  ('Wat is jouw meest onbenullige ergernis?'),
  ('Wat zou je tegen je twaalfjarige zelf zeggen?'),
  ('Welke fout zou jij maken tijdens een sollicitatiegesprek?'),
  ('Wat zou je veranderen als je één dag de baas was over Tripel Tales?'),
  ('Wat is het gekste dat je ooit gegeten hebt?'),
  ('Welke sport zou jij verbieden?'),
  ('Wat staat er op jouw bucketlist dat je niemand durft te vertellen?'),
  ('Wat is het slechtste cadeau dat je ooit gekregen of gegeven hebt?'),
  ('Over welke film zeg je dat je hem gezien hebt, terwijl dat eigenlijk niet zo is?'),
  ('Wat stop je in een tijdcapsule om de mensen van de toekomst te verwarren?'),
  ('Hoe heet jouw bandje en wat voor muziek maakt het?'),
  ('Wat is jouw excuus als je betrapt wordt met andermans lunch?'),
  ('Als jij een kerstkadootje was, wat zou je zijn en wie zou je krijgen?'),
  ('Welke zin zeg jij veel te vaak?'),
  ('Wat is jouw geheime plan voor de volgende vergadering die veel te lang duurt?'),
  ('Welk fabeldier zou jouw huisdier zijn?'),
  ('Wat is jouw meest omstreden mening over eten?'),
  ('Welke zin zou je graag eens op kantoor horen?')
on conflict (text) do nothing;

-- ---- de rondes ------------------------------------------------------------------------------------------------
create table if not exists public.wwi_rounds (
  id uuid primary key default gen_random_uuid(),
  question text not null,
  status text not null default 'answering' check (status in ('answering', 'guessing', 'done', 'expired')),
  created_by uuid not null references public.profiles(id),
  day date not null default ((now() at time zone 'Europe/Brussels')::date),
  created_at timestamptz not null default now(),
  guessing_at timestamptz,
  done_at timestamptz
);
alter table public.wwi_rounds add column if not exists group_round_id uuid references public.group_daily_rounds(id) on delete set null;
-- nooit twee actieve rondes tegelijk (de laatste verdedigingslinie naast de controle in wwi_start_round)
create unique index if not exists wwi_one_active on public.wwi_rounds ((true)) where status in ('answering', 'guessing');
drop index if exists public.wwi_one_per_day;   -- een eerdere versie liet één ronde per dag toe; nu is het één per quest-week

-- het antwoord zelf (zonder schrijver) ...
create table if not exists public.wwi_answers (
  id uuid primary key default gen_random_uuid(),
  round_id uuid not null references public.wwi_rounds(id) on delete cascade,
  body text not null check (char_length(body) between 2 and 300),
  created_at timestamptz not null default now()
);
create index if not exists wwi_answers_round_idx on public.wwi_answers (round_id);

-- ... en de schrijver, apart zodat die verborgen kan blijven
create table if not exists public.wwi_authors (
  answer_id uuid primary key references public.wwi_answers(id) on delete cascade,
  round_id uuid not null references public.wwi_rounds(id) on delete cascade,
  user_id uuid not null references public.profiles(id),
  unique (round_id, user_id)
);

create table if not exists public.wwi_guesses (
  id uuid primary key default gen_random_uuid(),
  round_id uuid not null references public.wwi_rounds(id) on delete cascade,
  answer_id uuid not null references public.wwi_answers(id) on delete cascade,
  guesser_id uuid not null references public.profiles(id),
  guessed_user_id uuid not null references public.profiles(id),
  correct boolean not null,
  created_at timestamptz not null default now(),
  unique (answer_id, guesser_id)
);
create index if not exists wwi_guesses_round_idx on public.wwi_guesses (round_id);

-- ---- toegang: lezen met regels, schrijven enkel via de functies -------------------------------------------------------
alter table public.wwi_questions enable row level security;
alter table public.wwi_rounds    enable row level security;
alter table public.wwi_answers   enable row level security;
alter table public.wwi_authors   enable row level security;
alter table public.wwi_guesses   enable row level security;

drop policy if exists "WWI questions: read" on public.wwi_questions;
create policy "WWI questions: read" on public.wwi_questions for select to authenticated using (public.is_app_member('officelore'));

drop policy if exists "WWI rounds: read" on public.wwi_rounds;
create policy "WWI rounds: read" on public.wwi_rounds for select to authenticated using (public.is_app_member('officelore'));

-- iemand mag zijn eigen schrijverrij altijd lezen; de rest pas als je zelf geraden hebt of de ronde afgelopen is
drop policy if exists "WWI authors: read" on public.wwi_authors;
create policy "WWI authors: read" on public.wwi_authors for select to authenticated using (
  public.is_app_member('officelore') and (
    user_id = auth.uid()
    or exists (select 1 from public.wwi_guesses g where g.round_id = wwi_authors.round_id and g.guesser_id = auth.uid())
    or exists (select 1 from public.wwi_rounds r where r.id = wwi_authors.round_id and r.status in ('done', 'expired'))
  ));

-- een antwoord is voor de anderen zichtbaar vanaf het raden; je eigen antwoord altijd
drop policy if exists "WWI answers: read" on public.wwi_answers;
create policy "WWI answers: read" on public.wwi_answers for select to authenticated using (
  public.is_app_member('officelore') and (
    exists (select 1 from public.wwi_rounds r where r.id = wwi_answers.round_id and r.status in ('guessing', 'done', 'expired'))
    or exists (select 1 from public.wwi_authors a where a.answer_id = wwi_answers.id and a.user_id = auth.uid())
  ));

-- je eigen gokken altijd; die van de anderen pas als de ronde klaar is
drop policy if exists "WWI guesses: read" on public.wwi_guesses;
create policy "WWI guesses: read" on public.wwi_guesses for select to authenticated using (
  public.is_app_member('officelore') and (
    guesser_id = auth.uid()
    or exists (select 1 from public.wwi_rounds r where r.id = wwi_guesses.round_id and r.status in ('done', 'expired'))
  ));

revoke all on public.wwi_questions, public.wwi_rounds, public.wwi_answers, public.wwi_authors, public.wwi_guesses from authenticated;
grant select on public.wwi_questions, public.wwi_rounds, public.wwi_answers, public.wwi_authors, public.wwi_guesses to authenticated;

-- XP netjes weghalen als een gok verdwijnt
create or replace function public.trg_fn_xp_cleanup_wwi_guess()
returns trigger as $$ begin perform public.xp_cleanup_by_source('who_wrote_it', old.id); return old; end; $$
language plpgsql security definer set search_path = public;
drop trigger if exists trg_xp_cleanup_wwi_guess_delete on public.wwi_guesses;
create trigger trg_xp_cleanup_wwi_guess_delete after delete on public.wwi_guesses for each row execute procedure public.trg_fn_xp_cleanup_wwi_guess();

-- ---- de spelregels (server) ---------------------------------------------------------------------------------------
create or replace function public._wwi_xp() returns int language sql immutable as $$ select 10 $$;

create or replace function public._wwi_member_count() returns int language sql stable security definer set search_path = public as $$
  select count(*)::int from public.app_memberships where app_id = 'officelore' and is_active
$$;

-- oude rondes opruimen: 48u zonder 3 antwoorden = vervallen, met 3+ = door naar het raden; raden sluit na 72u
create or replace function public.wwi_tidy()
returns void as $$
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  update public.wwi_rounds r set status = 'guessing', guessing_at = now()
   where r.status = 'answering' and r.created_at < now() - interval '48 hours'
     and (select count(*) from public.wwi_answers a where a.round_id = r.id) >= 3;
  update public.wwi_rounds r set status = 'expired', done_at = now()
   where r.status = 'answering' and r.created_at < now() - interval '48 hours';
  update public.wwi_rounds r set status = 'done', done_at = now()
   where r.status = 'guessing' and r.guessing_at < now() - interval '72 hours';
end;
$$ language plpgsql security definer set search_path = public;

create or replace function public.wwi_start_round()
returns uuid as $$
declare v_q text; v_id uuid; g public.group_daily_rounds;
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  perform public.wwi_tidy();
  if exists (select 1 from public.wwi_rounds where status in ('answering', 'guessing')) then
    raise exception 'Er loopt al een ronde. Maak die eerst af.';
  end if;
  select * into g from public.group_daily_rounds
   where kind = 'whowrote' and status = 'open' and starts_at <= now() and ends_at > now()
   order by starts_at desc limit 1;
  if g.id is null then raise exception 'Who Wrote It? is vandaag niet de Group Challenge.'; end if;
  if exists (select 1 from public.wwi_rounds where group_round_id = g.id and status <> 'expired') then
    raise exception 'Vandaag is de ronde al gespeeld.';
  end if;
  select text into v_q from public.wwi_questions
   where text not in (select question from public.wwi_rounds) order by random() limit 1;
  if v_q is null then select text into v_q from public.wwi_questions order by random() limit 1; end if;
  if v_q is null then raise exception 'Er zijn geen vragen.'; end if;
  insert into public.wwi_rounds (question, created_by, group_round_id) values (v_q, auth.uid(), g.id) returning id into v_id;
  return v_id;
end;
$$ language plpgsql security definer set search_path = public;

create or replace function public.wwi_submit_answer(p_round uuid, p_body text)
returns void as $$
declare v_body text := btrim(coalesce(p_body, '')); v_status text; v_aid uuid; v_gr uuid; g public.group_daily_rounds;
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  perform public.wwi_tidy();
  select status, group_round_id into v_status, v_gr from public.wwi_rounds where id = p_round for update;
  if v_status is null then raise exception 'Onbekende ronde'; end if;
  if v_status <> 'answering' then raise exception 'Je kan niet meer antwoorden in deze ronde.'; end if;
  if char_length(v_body) < 2 then raise exception 'Schrijf iets (minstens 2 tekens).'; end if;
  if char_length(v_body) > 300 then raise exception 'Maximaal 300 tekens.'; end if;
  if exists (select 1 from public.wwi_authors where round_id = p_round and user_id = auth.uid()) then raise exception 'Je hebt al geantwoord.'; end if;
  insert into public.wwi_answers (round_id, body) values (p_round, v_body) returning id into v_aid;
  insert into public.wwi_authors (answer_id, round_id, user_id) values (v_aid, p_round, auth.uid());
  -- je antwoord telt als deelname aan de Group Challenge van de dag (zolang die nog loopt)
  if v_gr is not null then
    select * into g from public.group_daily_rounds where id = v_gr for update;
    if g.id is not null and g.status = 'open' and g.ends_at > now()
       and not exists (select 1 from public.group_daily_entries where round_id = g.id and user_id = auth.uid()) then
      insert into public.group_daily_entries (round_id, user_id, content) values (g.id, auth.uid(), '{}'::jsonb);
      perform public._group_participated(g.id, auth.uid());
    end if;
  end if;
  -- iedereen heeft geantwoord: door naar het raden
  if (select count(*) from public.wwi_answers where round_id = p_round) >= public._wwi_member_count() then
    update public.wwi_rounds set status = 'guessing', guessing_at = now() where id = p_round;
  end if;
end;
$$ language plpgsql security definer set search_path = public;

create or replace function public.wwi_start_guessing(p_round uuid)
returns void as $$
declare v_status text;
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select status into v_status from public.wwi_rounds where id = p_round for update;
  if v_status is distinct from 'answering' then raise exception 'Het raden kan niet (meer) gestart worden.'; end if;
  if not exists (select 1 from public.wwi_authors where round_id = p_round and user_id = auth.uid()) then raise exception 'Enkel wie geantwoord heeft kan het raden starten.'; end if;
  if (select count(*) from public.wwi_answers where round_id = p_round) < 3 then raise exception 'Er zijn minstens 3 antwoorden nodig om te kunnen raden.'; end if;
  update public.wwi_rounds set status = 'guessing', guessing_at = now() where id = p_round;
end;
$$ language plpgsql security definer set search_path = public;

-- p_guesses: [{"answer_id": "...", "user_id": "..."}, ...]  voor alle antwoorden behalve je eigen
create or replace function public.wwi_submit_guesses(p_round uuid, p_guesses jsonb)
returns jsonb as $$
declare
  v_status text; v_need int; v_got int; v_correct int := 0; g jsonb; v_author uuid; v_gid uuid; v_ok boolean; v_xp int := public._wwi_xp();
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select status into v_status from public.wwi_rounds where id = p_round for update;
  if v_status is distinct from 'guessing' then raise exception 'Het raden is niet open voor deze ronde.'; end if;
  if not exists (select 1 from public.wwi_authors where round_id = p_round and user_id = auth.uid()) then raise exception 'Je deed niet mee aan deze ronde.'; end if;
  if exists (select 1 from public.wwi_guesses where round_id = p_round and guesser_id = auth.uid()) then raise exception 'Je hebt al geraden.'; end if;
  if jsonb_typeof(p_guesses) is distinct from 'array' then raise exception 'Ongeldige gokken.'; end if;

  select count(*) into v_need from public.wwi_answers a
   where a.round_id = p_round and not exists (select 1 from public.wwi_authors x where x.answer_id = a.id and x.user_id = auth.uid());
  v_got := jsonb_array_length(p_guesses);
  if v_got <> v_need then raise exception 'Je moet alle % andere antwoorden raden.', v_need; end if;

  for g in select * from jsonb_array_elements(p_guesses) loop
    select x.user_id into v_author from public.wwi_authors x
     where x.answer_id = (g->>'answer_id')::uuid and x.round_id = p_round and x.user_id <> auth.uid();
    if v_author is null then raise exception 'Ongeldig antwoord in je gokken.'; end if;
    if (g->>'user_id')::uuid = auth.uid() then raise exception 'Je kan jezelf niet raden.'; end if;
    if not exists (select 1 from public.app_memberships m where m.app_id = 'officelore' and m.is_active and m.user_id = (g->>'user_id')::uuid) then
      raise exception 'Onbekende speler.';
    end if;
    v_ok := (v_author = (g->>'user_id')::uuid);
    insert into public.wwi_guesses (round_id, answer_id, guesser_id, guessed_user_id, correct)
      values (p_round, (g->>'answer_id')::uuid, auth.uid(), (g->>'user_id')::uuid, v_ok) returning id into v_gid;
    if v_ok then
      v_correct := v_correct + 1;
      insert into public.xp_events (user_id, xp_type, source_type, source_id, points, description)
        values (auth.uid(), 'lore', 'who_wrote_it', v_gid, v_xp, 'Who Wrote It?: juist geraden');
    end if;
  end loop;

  -- iedereen die geantwoord heeft, heeft geraden: ronde klaar
  if not exists (select 1 from public.wwi_authors a where a.round_id = p_round
                  and not exists (select 1 from public.wwi_guesses gg where gg.round_id = p_round and gg.guesser_id = a.user_id)) then
    update public.wwi_rounds set status = 'done', done_at = now() where id = p_round;
  end if;
  return jsonb_build_object('correct', v_correct, 'total', v_need, 'xp', v_correct * v_xp);
end;
$$ language plpgsql security definer set search_path = public;

-- wie heeft al geantwoord / geraden in de lopende ronde? Enkel de namen, nooit welk antwoord van wie is.
create or replace function public.wwi_progress()
returns jsonb as $$
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object('round_id', a.round_id, 'user_id', a.user_id,
             'stage', case when exists (select 1 from public.wwi_guesses g where g.round_id = a.round_id and g.guesser_id = a.user_id) then 'guessed' else 'answered' end))
      from public.wwi_authors a join public.wwi_rounds r on r.id = a.round_id
     where r.status in ('answering', 'guessing')), '[]'::jsonb);
end;
$$ language plpgsql security definer set search_path = public;

grant execute on function public.wwi_tidy() to authenticated;
grant execute on function public.wwi_progress() to authenticated;
grant execute on function public.wwi_start_round() to authenticated;
grant execute on function public.wwi_submit_answer(uuid, text) to authenticated;
grant execute on function public.wwi_start_guessing(uuid) to authenticated;
grant execute on function public.wwi_submit_guesses(uuid, jsonb) to authenticated;

-- ---- de Group Challenge zelf ------------------------------------------------------------------------------------------
alter table public.group_daily_rounds drop constraint if exists group_daily_rounds_kind_check;
alter table public.group_daily_rounds add constraint group_daily_rounds_kind_check
  check (kind in ('nickname', 'poetry', 'emoji', 'chaos', 'quiz', 'dilemma', 'whowrote', 'mostlikely'));

-- de opdracht van de dag (kopie van de versie uit 0119, met één extra tak: Who Wrote It?)
create or replace function public._group_payload(d public.challenge_definitions, p_key text)
returns jsonb as $$
declare
  v_kind text := split_part(d.completion, ':', 2);
  v_row jsonb;
  v_cfg jsonb := public._challenge_config('group_daily_rewards', '{}'::jsonb);
begin
  if v_kind = 'nickname' then
    -- 0119: a person who is already on the Nickname Wall; everybody invents a NEW nickname for them
    select jsonb_build_object('person', q.person, 'text', 'Invent a NEW nickname for ' || q.person || '. Already on the Wall: ' || array_to_string(q.nicks[1:6], ', '))
      into v_row
      from (select n.person_real_name as person, array_agg(n.nickname order by n.created_at) as nicks
              from public.nicknames n where n.status = 'Actief' group by n.person_real_name
              order by md5(n.person_real_name || p_key) limit 1) q;
    if v_row is null then
      select jsonb_build_object('text', 'Invent a nickname for: ' || p.text) into v_row
        from public.chaos_prompts p where p.kind = 'group_nickname' and p.is_active order by md5(p.id::text || p_key) limit 1;
    end if;
  elsif v_kind = 'poetry' then
    select jsonb_build_object('text', pp.prompt_text) into v_row
      from public.poetry_prompts pp where pp.is_active and pp.is_daily_eligible order by md5(pp.id::text || p_key) limit 1;
  elsif v_kind = 'emoji' then
    select jsonb_build_object('nickname_id', n.id, 'text', n.nickname) into v_row
      from public.nicknames n where n.status = 'Actief' order by md5(n.id::text || p_key) limit 1;
  elsif v_kind = 'dilemma' then
    v_row := jsonb_build_object('text', 'Three dilemmas. Pick one each, then see who thinks alike.');
  elsif v_kind = 'whowrote' then
    v_row := jsonb_build_object('text', 'Everyone answers the same funny question anonymously. Then everyone guesses who wrote which answer: 10 XP for every right guess.');
  elsif v_kind = 'chaos' and d.prompt_kind = 'draw' then
    select jsonb_build_object('text', 'Draw this nickname: ' || n.nickname, 'sub', 'draw') into v_row
      from public.nicknames n where n.status = 'Actief' order by md5(n.id::text || p_key) limit 1;
  elsif v_kind = 'chaos' then
    select jsonb_build_object('text', p.text, 'sub', 'decree') into v_row
      from public.chaos_prompts p where p.kind = 'decree_topic' and p.is_active
      order by md5(p.id::text || p_key) limit 1;
  end if;
  return coalesce(v_row, '{}'::jsonb) || jsonb_build_object(
    'winner', case when v_kind in ('dilemma', 'whowrote') then '[]'::jsonb else coalesce(v_cfg->'winner', '[]'::jsonb) end,
    'min_participants', coalesce((v_cfg->>'min_participants')::int, 2));
end;
$$ language plpgsql stable security definer set search_path = public;

-- het einde van de dag (kopie van de versie uit 0112, met één extra tak: bij Who Wrote It? valt er niets te winnen)
create or replace function public._finalize_group_round(p_round uuid)
returns void as $$
declare
  r public.group_daily_rounds;
  v_top int; v_top_ms int;
begin
  select * into r from public.group_daily_rounds where id = p_round for update;
  if r.id is null or r.status <> 'open' or r.ends_at > now() then return; end if;

  if r.entry_count < r.min_participants then
    update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now(),
      no_winner_reason = 'Not enough entries: at least ' || r.min_participants || ' are needed for a winner.' where id = r.id;
    return;
  end if;

  if r.kind in ('dilemma', 'whowrote') then
    update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now(),
      no_winner_reason = case when r.kind = 'whowrote' then 'Nothing to win here: the XP came from every right guess.' else 'Nothing to win here: this one is about who thinks alike.' end where id = r.id;
    return;
  end if;

  if r.kind = 'quiz' then
    select max(e.score) into v_top from public.group_daily_entries e where e.round_id = r.id;
    if coalesce(v_top, 0) <= 0 then
      update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now(), no_winner_reason = 'Nobody scored a point.' where id = r.id;
      return;
    end if;
    select min(e.duration_ms) into v_top_ms from public.group_daily_entries e where e.round_id = r.id and e.score = v_top;
    insert into public.group_daily_winners (round_id, user_id, entry_id)
      select r.id, e.user_id, e.id from public.group_daily_entries e where e.round_id = r.id and e.score = v_top and e.duration_ms = v_top_ms;
  else
    select max(c) into v_top from (select count(*) as c from public.group_daily_votes v where v.round_id = r.id group by v.entry_id) q;
    if coalesce(v_top, 0) < 1 then
      update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now(), no_winner_reason = 'Nobody voted.' where id = r.id;
      return;
    end if;
    insert into public.group_daily_winners (round_id, user_id, entry_id)
      select r.id, e.user_id, e.id from public.group_daily_entries e
      where e.round_id = r.id and (select count(*) from public.group_daily_votes v where v.entry_id = e.id) = v_top;
  end if;
  update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now() where id = r.id;
end;
$$ language plpgsql security definer set search_path = public;

-- de Group Challenge in de dagelijkse pot (pick_weight 2: net als Would You Rather een dubbele kans)
insert into public.challenge_definitions
  (id, type, category, title, description, difficulty, event_type, target, requirements, reward_from_difficulty, completion, icon, requires, audience, pick_weight) values
  ('gd_whowrote', 'group_daily', 'social', 'Who Wrote It?', 'Everyone answers the same funny question anonymously. Then everyone guesses who wrote which answer.', 'normal', 'group_entry', 1, '{}', false, 'group:whowrote', '🕵️', null, 'everyone', 2)
on conflict (id) do update set
  title = excluded.title, description = excluded.description, event_type = excluded.event_type, completion = excluded.completion,
  icon = excluded.icon, requires = excluded.requires, is_active = true;

-- een eerdere versie van dit bestand maakte er een weekly group quest van: die is weg
update public.challenge_definitions set is_active = false where id = 'gw_whowrote';
update public.challenge_assignments set status = 'expired' where definition_id = 'gw_whowrote' and status = 'active' and progress = 0;

-- realtime: een nieuw antwoord of een afgesloten ronde verschijnt meteen bij de anderen
do $$ declare t text; begin
  foreach t in array array['wwi_rounds', 'wwi_answers', 'wwi_authors', 'wwi_guesses'] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then null;
    end;
  end loop;
end $$;
