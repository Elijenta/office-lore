-- =================================================================
-- 0129 — 🗳️ Most Likely To (dagelijkse Group Challenge)
--
-- Elke dag dat deze Group Challenge getrokken wordt, krijgt iedereen vijf stellingen:
-- 'Wie van ons is het meest waarschijnlijk om ... ?' (café, bier, romantisch, gewoon dwaas).
-- Je stemt bij elke stelling op een speler (jezelf mag ook). Pas als iedereen gestemd heeft, worden de uitslagen onthuld
-- (of wanneer de dag voorbij is). Meedoen = stemmen: dat telt als deelname aan de Group Challenge (de gewone deelnamebeloning).
-- Er is geen winnaar.
--
-- De stellingen staan op de server (mlt_statements); elke dag worden er vijf getrokken, eerst de stellingen die nog niet aan bod kwamen.
-- De stemmen van anderen zijn tijdens het stemmen onzichtbaar: de uitslag komt enkel via de Group Challenge-functie die ze pas toont als iedereen stemde.
--
-- Raakt vier bestaande functies van de Group Challenge aan (_group_payload, _ensure_group_round, _finalize_group_round, _group_round_json):
-- die staan hieronder als superset (met de takken van 0112, 0119 en 0126 plus een extra tak voor Most Likely To).
-- Vereist 0051, 0112, 0119 en 0126. Additief + idempotent: mag opnieuw gedraaid worden.
-- Draai je later 0112, 0119 of 0126 opnieuw, voer dan daarna dit bestand nog eens uit.
-- =================================================================

alter table public.group_daily_rounds drop constraint if exists group_daily_rounds_kind_check;
alter table public.group_daily_rounds add constraint group_daily_rounds_kind_check
  check (kind in ('nickname', 'poetry', 'emoji', 'chaos', 'quiz', 'dilemma', 'whowrote', 'mostlikely'));

create table if not exists public.mlt_statements (
  id serial primary key,
  text text not null unique,
  is_active boolean not null default true,
  used_at date
);
alter table public.mlt_statements enable row level security;        -- alleen de functies lezen dit

insert into public.mlt_statements (text) values
  ('de laatste pint van de avond te bestellen en dan toch nog twee te nemen'),
  ('een biertje te kiezen omdat het etiket zo mooi is'),
  ('de barman of barvrouw bij de voornaam te kennen'),
  ('als eerste de dansvloer op te gaan'),
  ('een bierviltje te bewaren als souvenir'),
  ('een rondje te geven zonder dat iemand erom vroeg'),
  ('de rekening ''even'' te vergeten'),
  ('in slaap te vallen in de taproom'),
  ('een toast uit te brengen op niks in het bijzonder'),
  ('op een terrasje te zitten bij tien graden'),
  ('een bierquiz te winnen'),
  ('een pintje te tappen met veel te veel schuim'),
  ('de laatste frietjes van de gedeelde schotel op te eten'),
  ('een bier ''te complex'' te vinden om te beoordelen en het toch een 9 te geven'),
  ('het café te overtuigen om nog een uurtje langer open te blijven'),
  ('aan de bar een wildvreemde te leren kennen en een uur te blijven praten'),
  ('een liefdesbriefje op een bierviltje te schrijven'),
  ('smoorverliefd te worden op iemand aan de bar'),
  ('te huilen bij een romantische film'),
  ('zomaar een bos bloemen te geven'),
  ('een romantisch etentje te organiseren, met kaarsen en frietjes'),
  ('een serenade te brengen in het café'),
  ('een eerste date in een kroeg te plannen'),
  ('zijn ex tegen te komen en te doen alsof er niks aan de hand is'),
  ('een slow te vragen op het einde van het feest'),
  ('een lief berichtje te sturen om drie uur ''s nachts'),
  ('verliefd te worden op een vakantie'),
  ('zijn gsm in het toilet te laten vallen'),
  ('te laat te komen en dat dan ''stijlvol'' te noemen'),
  ('op een stoel te klimmen om een speech te geven'),
  ('op reis zijn paspoort te vergeten'),
  ('het laatste stuk taart te stelen'),
  ('in zijn pyjama naar de bakker te gaan'),
  ('zijn sleutels in de koelkast te leggen'),
  ('een diepe discussie te beginnen over iets onbenulligs'),
  ('dezelfde mop drie keer te vertellen'),
  ('een fotobom te zijn op elke foto'),
  ('spontaan te beginnen zingen'),
  ('een tattoo te laten zetten op een impuls'),
  ('bij karaoke niet meer te stoppen'),
  ('te zeggen ''ik drink maar één biertje'' en dan pas om twee uur thuis te zijn'),
  ('zijn eigen verjaardag te vergeten'),
  ('te verdwalen in zijn eigen stad'),
  ('in oktober al de kerstversiering op te hangen'),
  ('te huilen van ontroering bij een cadeautje'),
  ('de wekker negen keer uit te drukken'),
  ('een plant te laten sterven'),
  ('het laatste woord te willen hebben'),
  ('een goed advies te geven dat hij zelf nooit opvolgt'),
  ('een feestje te verlaten zonder dag te zeggen'),
  ('als eerste in de zee te springen'),
  ('een eigen brouwerij te beginnen'),
  ('zijn frietjes te delen'),
  ('bij een quiz te beweren dat hij het antwoord wel wist'),
  ('de hele avond over één pintje te doen'),
  ('het gezelligst te zijn van de groep'),
  ('de groep bij elkaar te houden'),
  ('zijn levensverhaal te vertellen aan een taxichauffeur'),
  ('een koe te knuffelen als hij er een tegenkomt'),
  ('het bier te herkennen aan de geur alleen'),
  ('een nieuw bier te verzinnen en er een naam voor te kiezen die niemand kan uitspreken'),
  ('op oudejaarsavond al om half tien te willen gaan slapen'),
  ('de beste kroegmop van de avond te kennen'),
  ('een glas om te gooien en dan ''sorry'' te zeggen met een grijns'),
  ('iedereen te overtuigen om toch nog één spelletje te spelen'),
  ('alle muntjes voor de jukebox op één liedje te gebruiken'),
  ('een cocktail te bestellen in een bierkroeg')
on conflict (text) do nothing;

create or replace function public._mlt_member_count() returns int language sql stable security definer set search_path = public as $$
  select count(*)::int from public.app_memberships m where m.app_id = 'officelore' and m.is_active
$$;
revoke all on function public._mlt_member_count() from public, anon, authenticated;

-- vijf stellingen voor een dag: eerst wat nog niet getrokken werd
create or replace function public._group_mostlikely(p_key text)
returns jsonb as $$
declare v_ids int[]; v_out jsonb;
begin
  select array_agg(q.id) into v_ids from (
    select s.id from public.mlt_statements s where s.is_active
    order by (s.used_at is not null), md5(s.id::text || p_key) limit 5) q;
  update public.mlt_statements set used_at = current_date where id = any (coalesce(v_ids, '{}'));
  select coalesce(jsonb_agg(s.text order by md5(s.id::text || p_key)), '[]'::jsonb) into v_out from public.mlt_statements s where s.id = any (coalesce(v_ids, '{}'));
  return v_out;
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public._group_mostlikely(text) from public, anon, authenticated;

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
  elsif v_kind = 'mostlikely' then
    v_row := jsonb_build_object('text', 'Five questions: who of us is most likely to do it? Everyone votes. The results show once everyone has voted.');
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
    'winner', case when v_kind in ('dilemma', 'whowrote', 'mostlikely') then '[]'::jsonb else coalesce(v_cfg->'winner', '[]'::jsonb) end,
    'min_participants', coalesce((v_cfg->>'min_participants')::int, 2));
end;
$$ language plpgsql stable security definer set search_path = public;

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

  if r.kind in ('dilemma', 'whowrote', 'mostlikely') then
    update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now(),
      no_winner_reason = case when r.kind = 'whowrote' then 'Nothing to win here: the XP came from every right guess.' when r.kind = 'mostlikely' then 'Nothing to win here: this one is about who gets the most votes.' else 'Nothing to win here: this one is about who thinks alike.' end where id = r.id;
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

create or replace function public._ensure_group_round(p_assignment uuid)
returns public.group_daily_rounds as $$
declare
  a public.challenge_assignments;
  r public.group_daily_rounds;
  v_q jsonb; v_ans jsonb; v_kind text;
begin
  select * into r from public.group_daily_rounds where assignment_id = p_assignment;
  if found then return r; end if;
  perform pg_advisory_xact_lock(hashtext('group_round:' || p_assignment::text));
  select * into r from public.group_daily_rounds where assignment_id = p_assignment;
  if found then return r; end if;
  select * into a from public.challenge_assignments where id = p_assignment;
  v_kind := case when a.group_rule->>'mode' = 'avg_quiz' then 'quiz' else split_part(a.completion, ':', 2) end;
  if v_kind = 'quiz' then select g.questions, g.answers into v_q, v_ans from public._group_quiz(a.period_key) g; end if;
  if v_kind = 'dilemma' then v_q := public._group_dilemmas(a.period_key); end if;
  if v_kind = 'mostlikely' then v_q := public._group_mostlikely(a.period_key); end if;
  insert into public.group_daily_rounds (app_id, assignment_id, kind, day_key, prompt, questions, winner_lines, min_participants, starts_at, ends_at)
    values (a.app_id, a.id, v_kind, a.period_key, a.payload - 'winner' - 'min_participants', v_q,
            coalesce(a.payload->'winner', '[]'::jsonb), coalesce((a.payload->>'min_participants')::int, 2), a.starts_at, a.expires_at)
    returning * into r;
  if v_ans is not null then insert into public.group_daily_secrets (round_id, answers) values (r.id, v_ans); end if;
  return r;
end;
$$ language plpgsql security definer set search_path = public;

create or replace function public._group_round_json(r public.group_daily_rounds, p_uid uuid)
returns jsonb as $$
declare
  a public.challenge_assignments;
  v_entries jsonb;
begin
  select * into a from public.challenge_assignments where id = r.assignment_id;
  if r.status = 'open' then
    v_entries := case when r.kind = 'quiz' then '[]'::jsonb
      when r.kind = 'mostlikely' then case when (select count(*) from public.group_daily_entries e2 where e2.round_id = r.id) >= greatest(public._mlt_member_count(), 1)   -- the results show once everybody has voted
        then coalesce((select jsonb_agg(jsonb_build_object('id', e.id, 'user_id', e.user_id, 'content', e.content, 'mine', e.user_id = p_uid) order by e.created_at)
                       from public.group_daily_entries e where e.round_id = r.id), '[]'::jsonb) else '[]'::jsonb end
      when r.kind = 'dilemma' then case when exists (select 1 from public.group_daily_entries m where m.round_id = r.id and m.user_id = p_uid)     -- you see how the others chose once you chose yourself
        then coalesce((select jsonb_agg(jsonb_build_object('id', e.id, 'user_id', e.user_id, 'content', e.content, 'mine', e.user_id = p_uid) order by e.created_at)
                       from public.group_daily_entries e where e.round_id = r.id), '[]'::jsonb) else '[]'::jsonb end
      else coalesce((
      select jsonb_agg(jsonb_build_object('id', e.id, 'content', e.content, 'has_media', e.media is not null, 'mine', e.user_id = p_uid)
                       order by md5(e.id::text || p_uid::text))
      from public.group_daily_entries e where e.round_id = r.id), '[]'::jsonb) end;
  else
    v_entries := coalesce((
      select jsonb_agg(jsonb_build_object('id', e.id, 'user_id', e.user_id, 'content', e.content, 'has_media', e.media is not null,
                                          'score', e.score, 'duration_ms', e.duration_ms,
                                          'votes', (select count(*) from public.group_daily_votes v where v.entry_id = e.id),
                                          'winner', exists (select 1 from public.group_daily_winners w where w.round_id = r.id and w.user_id = e.user_id))
                       order by e.score desc nulls last, e.duration_ms, (select count(*) from public.group_daily_votes v where v.entry_id = e.id) desc, e.created_at)
      from public.group_daily_entries e where e.round_id = r.id), '[]'::jsonb);
  end if;
  return jsonb_build_object(
    'id', r.id, 'assignment_id', r.assignment_id, 'kind', r.kind, 'day_key', r.day_key, 'prompt', r.prompt, 'questions', r.questions,
    'status', r.status, 'starts_at', r.starts_at, 'ends_at', r.ends_at, 'entry_count', r.entry_count, 'vote_count', r.vote_count,
    'min_participants', r.min_participants, 'no_winner_reason', r.no_winner_reason,
    'reward', jsonb_build_object('participation', coalesce(a.reward->'lines', '[]'::jsonb), 'winner', r.winner_lines),
    'participants', coalesce((
      select jsonb_agg(jsonb_build_object('user_id', m.user_id, 'entered', exists (select 1 from public.group_daily_participants p where p.round_id = r.id and p.user_id = m.user_id))
                       order by pr.display_name)
      from public.app_memberships m join public.profiles pr on pr.id = m.user_id
      where m.app_id = 'officelore' and m.is_active), '[]'::jsonb),
    'my_entry', (select jsonb_build_object('id', e.id, 'content', e.content, 'has_media', e.media is not null, 'score', e.score, 'duration_ms', e.duration_ms)
                 from public.group_daily_entries e where e.round_id = r.id and e.user_id = p_uid),
    'my_vote', (select v.entry_id from public.group_daily_votes v where v.round_id = r.id and v.voter_id = p_uid),
    'quiz_started_at', (select t.started_at from public.group_daily_attempts t where t.round_id = r.id and t.user_id = p_uid),
    'entries', v_entries,
    'winners', coalesce((select jsonb_agg(w.user_id) from public.group_daily_winners w where w.round_id = r.id), '[]'::jsonb),
    'winner_claimed', (select w.claimed_at is not null from public.group_daily_winners w where w.round_id = r.id and w.user_id = p_uid)
  );
end;
$$ language plpgsql stable security definer set search_path = public;

-- jouw stemmen: één speler per stelling
create or replace function public.submit_group_mostlikely(p_round_id uuid, p_votes jsonb)
returns jsonb as $$
declare
  r public.group_daily_rounds;
  v_id uuid; v_i int; v_target text;
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into r from public.group_daily_rounds where id = p_round_id for update;
  if r.id is null or r.app_id <> 'officelore' or r.kind <> 'mostlikely' then raise exception 'Unknown challenge'; end if;
  if r.status <> 'open' or r.ends_at <= now() then raise exception 'This challenge has ended'; end if;
  if exists (select 1 from public.group_daily_entries where round_id = r.id and user_id = auth.uid()) then raise exception 'You already voted'; end if;
  if coalesce(jsonb_typeof(p_votes), '') <> 'array' or jsonb_array_length(p_votes) <> jsonb_array_length(r.questions) then raise exception 'Vote on every question'; end if;
  for v_i in 0..(jsonb_array_length(p_votes) - 1) loop
    v_target := p_votes->>v_i;
    if v_target is null or not exists (select 1 from public.app_memberships m where m.app_id = 'officelore' and m.is_active and m.user_id::text = v_target) then
      raise exception 'Choose a player for every question';
    end if;
  end loop;
  insert into public.group_daily_entries (round_id, user_id, content) values (r.id, auth.uid(), jsonb_build_object('votes', p_votes)) returning id into v_id;
  perform public._group_participated(r.id, auth.uid());
  return jsonb_build_object('status', 'entered', 'id', v_id);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.submit_group_mostlikely(uuid, jsonb) from public, anon;
grant execute on function public.submit_group_mostlikely(uuid, jsonb) to authenticated;

-- de Group Challenge in de dagelijkse pot (pick_weight 2, zoals Would You Rather en Who Wrote It?)
insert into public.challenge_definitions
  (id, type, category, title, description, difficulty, event_type, target, requirements, reward_from_difficulty, completion, icon, requires, audience, pick_weight) values
  ('gd_most_likely', 'group_daily', 'social', 'Most Likely To', 'Five questions: who of us is most likely to do it? Everyone votes, the results show once everyone has voted.', 'normal', 'group_entry', 1, '{}', false, 'group:mostlikely', '🗳️', null, 'everyone', 2)
on conflict (id) do update set
  title = excluded.title, description = excluded.description, event_type = excluded.event_type, completion = excluded.completion,
  icon = excluded.icon, requires = excluded.requires, is_active = true;
