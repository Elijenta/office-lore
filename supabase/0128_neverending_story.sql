-- =================================================================
-- 0128 — 📖 The Neverending Story (weekly group quest)
--
-- Samen een verhaal schrijven, één zin per persoon, in een vaste volgorde:
--   * wie het verhaal start schrijft de eerste zin; de anderen volgen in een willekeurige volgorde (die iedereen ziet)
--   * je ziet enkel de VORIGE zin, niet de rest van het verhaal (ook niet in de database: de tekst staat achter functies)
--   * als iedereen heeft geschreven wordt het volledige verhaal onthuld, met wie welke zin schreef
--
-- De quest is klaar als iedereen een zin schreef (elke deelnemer: 1 zin).
-- Spelregels: 3 tot 220 tekens per zin; één verhaal per quest-week; één lopend verhaal tegelijk;
-- een verhaal waar 7 dagen niemand meer iets aan toevoegde, vervalt.
--
-- Vereist 0015 (is_app_member), 0048-0053 (challenge-engine en groepsquests) en 0120.
-- Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

create table if not exists public.ns_stories (
  id uuid primary key default gen_random_uuid(),
  status text not null default 'writing' check (status in ('writing', 'done', 'expired')),
  created_by uuid not null references public.profiles(id),
  writers uuid[] not null,                          -- de volgorde
  turn int not null default 0,                      -- index in writers van wie nu aan de beurt is
  turn_started_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  done_at timestamptz
);
create unique index if not exists ns_one_active on public.ns_stories ((status)) where status = 'writing';

create table if not exists public.ns_sentences (
  story_id uuid not null references public.ns_stories(id) on delete cascade,
  pos int not null,
  user_id uuid not null references public.profiles(id),
  body text not null check (char_length(body) between 3 and 220),
  created_at timestamptz not null default now(),
  primary key (story_id, pos),
  unique (story_id, user_id)
);

alter table public.ns_stories   enable row level security;
alter table public.ns_sentences enable row level security;
drop policy if exists "NS stories: read" on public.ns_stories;
create policy "NS stories: read" on public.ns_stories for select to authenticated using (public.is_app_member('officelore'));
-- de zinnen zelf: enkel van een afgerond verhaal (tijdens het schrijven loopt alles via ns_state)
drop policy if exists "NS sentences: read" on public.ns_sentences;
create policy "NS sentences: read" on public.ns_sentences for select to authenticated using (
  public.is_app_member('officelore')
  and exists (select 1 from public.ns_stories s where s.id = story_id and s.status = 'done'));
revoke all on public.ns_stories, public.ns_sentences from authenticated;
grant select on public.ns_stories, public.ns_sentences to authenticated;

create or replace function public._ns_member_ids()
returns uuid[] as $$
  select coalesce(array_agg(m.user_id), '{}') from public.app_memberships m where m.app_id = 'officelore' and m.is_active;
$$ language sql stable security definer set search_path = public;
revoke all on function public._ns_member_ids() from public, anon, authenticated;

-- een verhaal waar al 7 dagen niets aan gebeurde vervalt
create or replace function public.ns_tidy() returns void as $$
begin
  update public.ns_stories set status = 'expired' where status = 'writing' and turn_started_at < now() - interval '7 days';
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ns_tidy() from public, anon;

-- start het verhaal van deze week met de openingszin
create or replace function public.ns_start(p_body text)
returns uuid as $$
declare
  v_body text := btrim(coalesce(p_body, ''));
  v_id uuid;
  v_order uuid[];
  a public.challenge_assignments;
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  perform public.ns_tidy();
  if char_length(v_body) < 3 then raise exception 'Schrijf een zin (minstens 3 tekens).'; end if;
  if char_length(v_body) > 220 then raise exception 'Maximaal 220 tekens.'; end if;
  if exists (select 1 from public.ns_stories where status = 'writing') then raise exception 'Er loopt al een verhaal. Schrijf dat eerst af.'; end if;
  select * into a from public.challenge_assignments
   where app_id = 'officelore' and definition_id = 'gw_neverending' and user_id is null
     and status in ('active', 'completed') and starts_at <= now() and expires_at > now()
   order by starts_at desc limit 1;
  if a.id is null then raise exception 'The Neverending Story is deze week geen groepsquest.'; end if;
  if exists (select 1 from public.ns_stories where created_at >= a.starts_at and status <> 'expired') then
    raise exception 'Deze week is het verhaal al geschreven.';
  end if;
  select array_agg(u order by random()) into v_order from unnest(public._ns_member_ids()) u where u <> auth.uid();
  v_order := array_prepend(auth.uid(), coalesce(v_order, '{}'));
  insert into public.ns_stories (created_by, writers) values (auth.uid(), v_order) returning id into v_id;
  insert into public.ns_sentences (story_id, pos, user_id, body) values (v_id, 0, auth.uid(), v_body);
  update public.ns_stories set turn = 1, turn_started_at = now(),
         status = case when array_length(v_order, 1) <= 1 then 'done' else 'writing' end,
         done_at = case when array_length(v_order, 1) <= 1 then now() end
   where id = v_id;
  perform public._challenge_event(auth.uid(), 'ns_written', 1, null, jsonb_build_object('story', v_id), 'ns_written:' || v_id::text || ':' || auth.uid()::text);
  return v_id;
end;
$$ language plpgsql security definer set search_path = public;

-- voeg jouw zin toe (enkel als je aan de beurt bent)
create or replace function public.ns_write(p_story uuid, p_body text)
returns void as $$
declare
  v_body text := btrim(coalesce(p_body, ''));
  s public.ns_stories;
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  perform public.ns_tidy();
  select * into s from public.ns_stories where id = p_story for update;
  if s.id is null then raise exception 'Onbekend verhaal'; end if;
  if s.status <> 'writing' then raise exception 'Dit verhaal loopt niet meer.'; end if;
  if s.writers[s.turn + 1] is distinct from auth.uid() then raise exception 'Je bent nog niet aan de beurt.'; end if;
  if char_length(v_body) < 3 then raise exception 'Schrijf een zin (minstens 3 tekens).'; end if;
  if char_length(v_body) > 220 then raise exception 'Maximaal 220 tekens.'; end if;
  insert into public.ns_sentences (story_id, pos, user_id, body) values (s.id, s.turn, auth.uid(), v_body);
  if s.turn + 1 >= array_length(s.writers, 1) then
    update public.ns_stories set status = 'done', done_at = now(), turn = s.turn + 1, turn_started_at = now() where id = s.id;
  else
    update public.ns_stories set turn = s.turn + 1, turn_started_at = now() where id = s.id;
  end if;
  perform public._challenge_event(auth.uid(), 'ns_written', 1, null, jsonb_build_object('story', s.id), 'ns_written:' || s.id::text || ':' || auth.uid()::text);
end;
$$ language plpgsql security definer set search_path = public;

-- alles wat de speler mag zien: de laatste 6 verhalen (de vorige zin enkel als jij aan de beurt bent)
create or replace function public.ns_state()
returns jsonb as $$
declare v_uid uuid := auth.uid();
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  perform public.ns_tidy();
  return jsonb_build_object('stories', coalesce((
    select jsonb_agg(x.j order by x.created_at desc) from (
      select s.created_at, jsonb_build_object(
        'id', s.id, 'status', s.status, 'created_by', s.created_by, 'created_at', s.created_at, 'done_at', s.done_at,
        'turn_started_at', s.turn_started_at,
        'order', to_jsonb(s.writers),
        'turn', s.turn,
        'written', coalesce((select jsonb_agg(z.user_id order by z.pos) from public.ns_sentences z where z.story_id = s.id), '[]'::jsonb),
        'my_turn', s.status = 'writing' and s.writers[s.turn + 1] = v_uid,
        'previous', case when s.status = 'writing' and s.writers[s.turn + 1] = v_uid
                         then (select z.body from public.ns_sentences z where z.story_id = s.id order by z.pos desc limit 1) end,
        'mine', (select z.body from public.ns_sentences z where z.story_id = s.id and z.user_id = v_uid),
        'sentences', case when s.status = 'done'
                          then (select jsonb_agg(jsonb_build_object('pos', z.pos, 'user_id', z.user_id, 'body', z.body) order by z.pos)
                                from public.ns_sentences z where z.story_id = s.id) end
      ) as j
      from public.ns_stories s where s.status <> 'expired' order by s.created_at desc limit 6) x), '[]'::jsonb));
end;
$$ language plpgsql security definer set search_path = public;

revoke all on function public.ns_start(text), public.ns_write(uuid, text), public.ns_state() from public, anon;
grant execute on function public.ns_start(text), public.ns_write(uuid, text), public.ns_state() to authenticated;

-- ---- de quest zelf -----------------------------------------------------------------------------------------
insert into public.challenge_event_categories (event_type, category) values ('ns_written', 'social')
on conflict (event_type) do update set category = excluded.category;

update public.challenge_config set value = value || '{
      "gw_neverending": [ {"kind":"player_xp","amount":35}, {"kind":"gauntlet_fragments","amount":1}, {"kind":"mystery","amount":1,"chance":0.30} ]
   }'::jsonb
 where key = 'weekly_rewards';

insert into public.challenge_definitions
  (id, type, category, title, description, difficulty, event_type, target, requirements, reward_from_difficulty, reward_key, completion, icon, requires, audience, group_rule) values
  ('gw_neverending', 'group_weekly', 'social', 'The Neverending Story', 'Together you write one story, one sentence each. You only see the sentence before yours. At the end the whole story is revealed.', 'normal', 'ns_written', 1, '{}', false, 'weekly_rewards', 'auto', '📖', null, 'everyone',
     '{"mode":"each","events":["ns_written"],"per_member":1}'::jsonb)
on conflict (id) do update set
  category = excluded.category, title = excluded.title, description = excluded.description, difficulty = excluded.difficulty, event_type = excluded.event_type,
  target = excluded.target, reward_key = excluded.reward_key, icon = excluded.icon, requires = excluded.requires, group_rule = excluded.group_rule, is_active = true;

-- realtime: een nieuwe zin of een afgerond verhaal verschijnt meteen bij de anderen
do $$ begin
  begin
    alter publication supabase_realtime add table public.ns_stories;
  exception when duplicate_object then null;
  end;
end $$;
