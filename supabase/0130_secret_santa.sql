-- =================================================================
-- 0130 — 🎅 Secret Santa (kerstevent) — fase 2: kern
--
-- Wat zit hierin:
--   * ss_events        configuratie per event/jaar (data, min. opties, box-grenzen), tijdzone Europe/Brussels
--   * ss_participants  wie meedoet
--   * ss_assignments   wie is wiens Secret Santa (vooraf server-side gemaakt als één kring: niemand trekt zichzelf)
--   * ss_packages / ss_package_parts   het pakket van elke Santa en de drafts per onderdeel
--   * ss_styles        briefpapier, manuscriptstijlen, lakzegels, tegoedbonnen, inpakpapier, linten, strikken
--
-- Geheimhouding: de tabellen met toewijzingen en pakketten hebben GEEN select-recht voor spelers.
-- Alles loopt via security-definer functies die toegang, datum en eigenaar server-side controleren.
--   * ss_get_state()      jouw event, jouw toewijzing (pas ná het trekken), jouw drafts, tellers zonder namen
--   * ss_draw_card(slot)  het kaartje trekken (de toewijzing stond al vast; een tweede keer geeft hetzelfde)
--   * ss_save_part(...)   draft van een onderdeel bewaren (valideert lengtes en stijlen; geweigerd na de deadline)
--
-- Het event starten (toewijzingen maken) doe je zelf in de SQL editor:
--     select public.ss_admin_start_event('christmas-2026');
-- Fase 3 (Gift Box, inpakken, verzegelen) en fase 4 (boom, onthulling) volgen in latere migraties.
--
-- Vereist 0015 (is_app_member). Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

-- ---------- configuratie ----------
create table if not exists public.ss_events (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null,
  year int not null,
  starts_at timestamptz not null,
  deadline_at timestamptz not null,
  reveal_at timestamptz not null,
  status text not null default 'draft' check (status in ('draft', 'active', 'closed')),
  config jsonb not null default '{"min_options": 3, "min_text_options": 2, "box_min": 1, "box_max": 3}'::jsonb,
  created_at timestamptz not null default now(),
  check (starts_at < deadline_at and deadline_at < reveal_at)
);

create table if not exists public.ss_participants (
  event_id uuid not null references public.ss_events(id) on delete cascade,
  user_id uuid not null references public.profiles(id),
  primary key (event_id, user_id)
);

create table if not exists public.ss_assignments (
  event_id uuid not null references public.ss_events(id) on delete cascade,
  giver_id uuid not null references public.profiles(id),
  receiver_id uuid not null references public.profiles(id),
  card_slot smallint check (card_slot between 0 and 2),
  drawn_at timestamptz,
  primary key (event_id, giver_id),
  unique (event_id, receiver_id),
  check (giver_id <> receiver_id)
);

create table if not exists public.ss_packages (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.ss_events(id) on delete cascade,
  giver_id uuid not null references public.profiles(id),
  receiver_id uuid not null references public.profiles(id),
  status text not null default 'draft' check (status in ('draft', 'sealed', 'opened', 'elves')),
  wrap jsonb not null default '{}'::jsonb,
  sealed_at timestamptz,
  opened_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (event_id, giver_id),
  check (giver_id <> receiver_id)
);

create table if not exists public.ss_package_parts (
  package_id uuid not null references public.ss_packages(id) on delete cascade,
  kind text not null check (kind in ('letter', 'title', 'poem', 'coupon', 'box')),
  content jsonb not null default '{}'::jsonb,
  is_complete boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (package_id, kind)
);

create table if not exists public.ss_styles (
  kind text not null check (kind in ('paper', 'manuscript', 'seal', 'coupon', 'wrap_paper', 'ribbon', 'bow')),
  id text not null,
  label text not null,
  sort int not null default 0,
  event_id uuid references public.ss_events(id) on delete cascade,   -- null = voor alle jaren
  is_active boolean not null default true,
  primary key (kind, id)
);

-- RLS: configuratie en stijlen zijn voor alle leden leesbaar; toewijzingen en pakketten voor niemand rechtstreeks
alter table public.ss_events       enable row level security;
alter table public.ss_participants enable row level security;
alter table public.ss_assignments  enable row level security;
alter table public.ss_packages     enable row level security;
alter table public.ss_package_parts enable row level security;
alter table public.ss_styles       enable row level security;
drop policy if exists "SS events: read" on public.ss_events;
create policy "SS events: read" on public.ss_events for select to authenticated
  using (public.is_app_member('officelore') and status <> 'draft');
drop policy if exists "SS participants: read" on public.ss_participants;
create policy "SS participants: read" on public.ss_participants for select to authenticated using (public.is_app_member('officelore'));
drop policy if exists "SS styles: read" on public.ss_styles;
create policy "SS styles: read" on public.ss_styles for select to authenticated using (public.is_app_member('officelore'));
revoke all on public.ss_events, public.ss_participants, public.ss_assignments, public.ss_packages, public.ss_package_parts, public.ss_styles from authenticated, anon;
grant select on public.ss_events, public.ss_participants, public.ss_styles to authenticated;

-- ---------- het event van 2026 (staat op 'draft' tot je het start) ----------
insert into public.ss_events (slug, name, year, starts_at, deadline_at, reveal_at)
values ('christmas-2026', 'Secret Santa', 2026,
        timestamp '2026-12-11 09:00' at time zone 'Europe/Brussels',
        timestamp '2026-12-22 23:59' at time zone 'Europe/Brussels',
        timestamp '2026-12-24 00:00' at time zone 'Europe/Brussels')
on conflict (slug) do nothing;

-- het pakket kan geopend worden vanaf 24 december (middernacht, Belgische tijd); een nog niet gestart event krijgt dat ook als het eerder op 18:00 stond
update public.ss_events set reveal_at = timestamp '2026-12-24 00:00' at time zone 'Europe/Brussels'
 where slug = 'christmas-2026' and status = 'draft' and reveal_at <> timestamp '2026-12-24 00:00' at time zone 'Europe/Brussels';

insert into public.ss_styles (kind, id, label, sort) values
  ('paper', 'cream', 'Crème', 1), ('paper', 'holly', 'Hulst', 2), ('paper', 'snow', 'Sneeuw', 3), ('paper', 'rose', 'Roos', 4), ('paper', 'night', 'Nacht', 5),
  ('manuscript', 'parchment', 'Perkament', 1), ('manuscript', 'ink', 'Inkt', 2), ('manuscript', 'gold', 'Goud', 3),
  ('seal', 'gold', 'Goud', 1), ('seal', 'red', 'Rood', 2), ('seal', 'green', 'Groen', 3), ('seal', 'blue', 'Blauw', 4),
  ('coupon', 'gold', 'Goud', 1), ('coupon', 'red', 'Bordeaux', 2), ('coupon', 'green', 'Hulst', 3), ('coupon', 'snow', 'Sneeuw', 4),
  ('wrap_paper', 'green', 'Dennengroen', 1), ('wrap_paper', 'red', 'Bordeaux', 2), ('wrap_paper', 'gold', 'Goud', 3), ('wrap_paper', 'snow', 'Sneeuwvlokken', 4), ('wrap_paper', 'stripe', 'Snoepstreep', 5),
  ('ribbon', 'gold', 'Goud', 1), ('ribbon', 'red', 'Rood', 2), ('ribbon', 'white', 'Wit', 3), ('ribbon', 'green', 'Groen', 4),
  ('bow', 'classic', 'Klassiek', 1), ('bow', 'double', 'Dubbele lus', 2), ('bow', 'star', 'Ster', 3), ('bow', 'bell', 'Belletje', 4)
on conflict (kind, id) do nothing;

-- ---------- hulpfuncties (niet aanroepbaar door spelers) ----------
create or replace function public._ss_event()
returns public.ss_events as $$
  select e.* from public.ss_events e where e.status = 'active' order by e.starts_at desc limit 1;
$$ language sql stable security definer set search_path = public;
revoke all on function public._ss_event() from public, anon, authenticated;

-- platte tekst: geen stuurtekens, normale regeleinden, maximumlengte
create or replace function public._ss_txt(p text, p_max int, p_label text)
returns text as $$
declare v text := regexp_replace(replace(coalesce(p, ''), E'\r\n', E'\n'), '[\x01-\x08\x0B\x0C\x0E-\x1F]', '', 'g');
begin
  if char_length(v) > p_max then raise exception '% is te lang (maximaal % tekens).', p_label, p_max; end if;
  return v;
end;
$$ language plpgsql immutable;
revoke all on function public._ss_txt(text, int, text) from public, anon, authenticated;

-- een stijl-id controleren (leeg = de eerste actieve van die soort)
create or replace function public._ss_style(p_kind text, p_id text, p_event uuid)
returns text as $$
declare v text;
begin
  if coalesce(p_id, '') = '' then
    select id into v from public.ss_styles where kind = p_kind and is_active and (event_id is null or event_id = p_event) order by sort limit 1;
    return v;
  end if;
  select id into v from public.ss_styles where kind = p_kind and id = p_id and is_active and (event_id is null or event_id = p_event);
  if v is null then raise exception 'Onbekende stijl.'; end if;
  return v;
end;
$$ language plpgsql stable security definer set search_path = public;
revoke all on function public._ss_style(text, text, uuid) from public, anon, authenticated;

-- schoonmaken + begrenzen van een draft (mag onvolledig zijn)
create or replace function public._ss_clean_part(p_kind text, p_content jsonb, p_event uuid)
returns jsonb as $$
declare c jsonb := coalesce(p_content, '{}'::jsonb);
begin
  if jsonb_typeof(c) <> 'object' then raise exception 'Ongeldige inhoud.'; end if;
  if p_kind = 'letter' then
    return jsonb_build_object('text', public._ss_txt(c->>'text', 2000, 'De brief'),
                              'paper', public._ss_style('paper', c->>'paper', p_event),
                              'seal', public._ss_style('seal', c->>'seal', p_event));
  elsif p_kind = 'title' then
    return jsonb_build_object('text', public._ss_txt(c->>'text', 40, 'De titel'),
                              'why', public._ss_txt(c->>'why', 200, 'De toelichting'));
  elsif p_kind = 'poem' then
    return jsonb_build_object('title', public._ss_txt(c->>'title', 60, 'De titel van het gedicht'),
                              'text', public._ss_txt(c->>'text', 1500, 'Het gedicht'),
                              'style', public._ss_style('manuscript', c->>'style', p_event));
  elsif p_kind = 'coupon' then
    return jsonb_build_object('title', public._ss_txt(c->>'title', 50, 'De titel van de tegoedbon'),
                              'description', public._ss_txt(c->>'description', 300, 'De beschrijving'),
                              'design', public._ss_style('coupon', c->>'design', p_event),
                              'message', public._ss_txt(c->>'message', 120, 'De boodschap'));
  end if;
  raise exception 'Dit onderdeel is nog niet beschikbaar.';
end;
$$ language plpgsql stable security definer set search_path = public;
revoke all on function public._ss_clean_part(text, jsonb, uuid) from public, anon, authenticated;

-- telt een onderdeel als "voltooid"? (leeg of te kort telt niet)
create or replace function public._ss_part_complete(p_kind text, c jsonb)
returns boolean as $$
begin
  if p_kind = 'letter' then return char_length(btrim(coalesce(c->>'text', ''))) >= 20; end if;
  if p_kind = 'title'  then return char_length(btrim(coalesce(c->>'text', ''))) >= 3; end if;
  if p_kind = 'poem'   then
    return char_length(btrim(coalesce(c->>'title', ''))) >= 2
       and char_length(btrim(coalesce(c->>'text', ''))) >= 30
       and (select count(*) from regexp_split_to_table(coalesce(c->>'text', ''), E'\n') l where btrim(l) <> '') >= 2;
  end if;
  if p_kind = 'coupon' then
    return char_length(btrim(coalesce(c->>'title', ''))) >= 3 and char_length(btrim(coalesce(c->>'description', ''))) >= 10;
  end if;
  return false;   -- 'box': komt in fase 3
end;
$$ language plpgsql immutable;
revoke all on function public._ss_part_complete(text, jsonb) from public, anon, authenticated;

-- is er al iets ingevuld? (voor de status "In progress")
create or replace function public._ss_part_touched(c jsonb)
returns boolean as $$
  select exists (select 1 from jsonb_each_text(coalesce(c, '{}'::jsonb)) e
                  where e.key in ('text', 'title', 'why', 'description', 'message') and btrim(e.value) <> '');
$$ language sql immutable;
revoke all on function public._ss_part_touched(jsonb) from public, anon, authenticated;

-- samenvatting van een pakket: status per onderdeel en of het verzegeld mag worden
create or replace function public._ss_pkg_summary(p_pkg uuid, p_cfg jsonb)
returns jsonb as $$
declare
  v_parts jsonb := '{}'::jsonb; k text; r public.ss_package_parts;
  v_done int := 0; v_text int := 0; v_box boolean := false;
begin
  foreach k in array array['letter', 'title', 'poem', 'coupon', 'box'] loop
    select * into r from public.ss_package_parts where package_id = p_pkg and kind = k;
    v_parts := v_parts || jsonb_build_object(k, case when r.package_id is null then 'none'
                                                     when r.is_complete then 'done'
                                                     when public._ss_part_touched(r.content) then 'progress'
                                                     else 'none' end);
    if r.package_id is not null and r.is_complete then
      v_done := v_done + 1;
      if k = 'box' then v_box := true; else v_text := v_text + 1; end if;
    end if;
  end loop;
  return jsonb_build_object('parts', v_parts, 'done', v_done, 'text_done', v_text, 'box_done', v_box,
    'can_seal', v_box and v_text >= coalesce((p_cfg->>'min_text_options')::int, 2) and v_done >= coalesce((p_cfg->>'min_options')::int, 3));
end;
$$ language plpgsql stable security definer set search_path = public;
revoke all on function public._ss_pkg_summary(uuid, jsonb) from public, anon, authenticated;

-- ---------- event starten (SQL editor, niet voor spelers) ----------
-- Maakt de toewijzingen als één willekeurige kring: iedereen krijgt precies één ontvanger en is precies één keer
-- ontvanger, niemand trekt zichzelf. Zonder vaste deelnemerslijst worden alle actieve leden deelnemer.
create or replace function public.ss_admin_start_event(p_slug text)
returns jsonb as $$
declare
  e public.ss_events;
  v_order uuid[];
  n int;
  i int;
begin
  select * into e from public.ss_events where slug = p_slug for update;
  if e.id is null then raise exception 'Onbekend event: %', p_slug; end if;
  if exists (select 1 from public.ss_assignments where event_id = e.id) then
    raise exception 'Dit event is al gestart (de toewijzingen bestaan al).';
  end if;
  if not exists (select 1 from public.ss_participants where event_id = e.id) then
    insert into public.ss_participants (event_id, user_id)
    select e.id, m.user_id from public.app_memberships m where m.app_id = 'officelore' and m.is_active;
  end if;
  select array_agg(user_id order by random()) into v_order from public.ss_participants where event_id = e.id;
  n := coalesce(array_length(v_order, 1), 0);
  if n < 2 then raise exception 'Je hebt minstens 2 deelnemers nodig (nu %).', n; end if;
  for i in 1..n loop
    insert into public.ss_assignments (event_id, giver_id, receiver_id) values (e.id, v_order[i], v_order[(i % n) + 1]);
    insert into public.ss_packages (event_id, giver_id, receiver_id) values (e.id, v_order[i], v_order[(i % n) + 1]);
  end loop;
  update public.ss_events set status = 'active' where id = e.id;
  return jsonb_build_object('event', e.slug, 'participants', n);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_admin_start_event(text) from public, anon, authenticated;

-- ---------- alles wat de speler mag zien ----------
create or replace function public.ss_get_state()
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
  a public.ss_assignments;
  p public.ss_packages;
  v_part boolean;
  v_started boolean;
  v_out jsonb;
  v_parts jsonb;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null then return jsonb_build_object('now', now(), 'event', null); end if;
  v_started := now() >= e.starts_at;
  v_out := jsonb_build_object('now', now(), 'event', jsonb_build_object(
    'id', e.id, 'slug', e.slug, 'name', e.name, 'year', e.year, 'starts_at', e.starts_at, 'deadline_at', e.deadline_at,
    'reveal_at', e.reveal_at, 'config', e.config, 'started', v_started, 'locked', now() > e.deadline_at, 'revealed', now() >= e.reveal_at));
  select exists (select 1 from public.ss_participants where event_id = e.id and user_id = v_uid) into v_part;
  v_out := v_out || jsonb_build_object('participant', v_part);
  if not v_part or not v_started then return v_out; end if;

  select * into a from public.ss_assignments where event_id = e.id and giver_id = v_uid;
  v_out := v_out || jsonb_build_object('assignment', jsonb_build_object(
    'drawn', a.drawn_at is not null, 'card_slot', case when a.drawn_at is not null then a.card_slot end,
    'receiver_id', case when a.drawn_at is not null then a.receiver_id end));
  if a.drawn_at is not null then
    select * into p from public.ss_packages where event_id = e.id and giver_id = v_uid;
    if p.id is not null then
      select coalesce(jsonb_object_agg(kind, jsonb_build_object('content', content, 'complete', is_complete)), '{}'::jsonb)
        into v_parts from public.ss_package_parts where package_id = p.id;
      v_out := v_out || jsonb_build_object('package', jsonb_build_object(
        'status', p.status, 'wrap', p.wrap, 'sealed_at', p.sealed_at, 'parts', v_parts, 'summary', public._ss_pkg_summary(p.id, e.config)));
    end if;
  end if;
  -- tellers zonder namen of inhoud
  v_out := v_out || jsonb_build_object('progress', jsonb_build_object(
    'participants', (select count(*) from public.ss_participants where event_id = e.id),
    'cards_drawn', (select count(*) from public.ss_assignments where event_id = e.id and drawn_at is not null),
    'ready', (select count(*) from public.ss_packages k where k.event_id = e.id and (k.status in ('sealed', 'opened', 'elves')
              or (public._ss_pkg_summary(k.id, e.config)->>'can_seal')::boolean)),
    'delivered', (select count(*) from public.ss_packages where event_id = e.id and status in ('sealed', 'opened', 'elves')),
    'opened', (select count(*) from public.ss_packages where event_id = e.id and status = 'opened')));
  v_out := v_out || jsonb_build_object('styles', coalesce((
    select jsonb_agg(jsonb_build_object('kind', s.kind, 'id', s.id, 'label', s.label) order by s.kind, s.sort)
      from public.ss_styles s where s.is_active and (s.event_id is null or s.event_id = e.id)), '[]'::jsonb));
  return v_out;
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_get_state() from public, anon;
grant execute on function public.ss_get_state() to authenticated;

-- ---------- het kaartje trekken ----------
-- De toewijzing stond al vast. Het kaartje (0, 1 of 2) is alleen de onthulling; een tweede keer geeft hetzelfde terug.
create or replace function public.ss_draw_card(p_slot int)
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
  a public.ss_assignments;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null or now() < e.starts_at then raise exception 'Het Secret Santa-event is nog niet gestart.'; end if;
  if p_slot is null or p_slot not between 0 and 2 then raise exception 'Kies een van de drie kaartjes.'; end if;
  select * into a from public.ss_assignments where event_id = e.id and giver_id = v_uid for update;
  if a.giver_id is null then raise exception 'Je doet dit jaar niet mee aan Secret Santa.'; end if;
  if a.drawn_at is null then
    update public.ss_assignments set drawn_at = now(), card_slot = p_slot where event_id = e.id and giver_id = v_uid returning * into a;
    return jsonb_build_object('receiver_id', a.receiver_id, 'card_slot', a.card_slot, 'new', true);
  end if;
  return jsonb_build_object('receiver_id', a.receiver_id, 'card_slot', a.card_slot, 'new', false);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_draw_card(int) from public, anon;
grant execute on function public.ss_draw_card(int) to authenticated;

-- ---------- een draft bewaren ----------
create or replace function public.ss_save_part(p_kind text, p_content jsonb)
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
  a public.ss_assignments;
  p public.ss_packages;
  v_clean jsonb;
  v_complete boolean;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null or now() < e.starts_at then raise exception 'Het Secret Santa-event is nog niet gestart.'; end if;
  if now() > e.deadline_at then raise exception 'De deadline is voorbij: je pakket is vergrendeld.'; end if;
  if p_kind not in ('letter', 'title', 'poem', 'coupon') then raise exception 'Dit onderdeel is nog niet beschikbaar.'; end if;
  select * into a from public.ss_assignments where event_id = e.id and giver_id = v_uid;
  if a.giver_id is null then raise exception 'Je doet dit jaar niet mee aan Secret Santa.'; end if;
  if a.drawn_at is null then raise exception 'Trek eerst je Secret Santa-kaartje.'; end if;
  select * into p from public.ss_packages where event_id = e.id and giver_id = v_uid for update;
  if p.id is null then raise exception 'Je pakket bestaat niet.'; end if;
  if p.status <> 'draft' then raise exception 'Je pakket is al verzegeld.'; end if;
  v_clean := public._ss_clean_part(p_kind, p_content, e.id);
  v_complete := public._ss_part_complete(p_kind, v_clean);
  insert into public.ss_package_parts (package_id, kind, content, is_complete, updated_at)
  values (p.id, p_kind, v_clean, v_complete, now())
  on conflict (package_id, kind) do update set content = excluded.content, is_complete = excluded.is_complete, updated_at = now();
  update public.ss_packages set updated_at = now() where id = p.id;
  return jsonb_build_object('kind', p_kind, 'complete', v_complete, 'content', v_clean, 'summary', public._ss_pkg_summary(p.id, e.config));
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_save_part(text, jsonb) from public, anon;
grant execute on function public.ss_save_part(text, jsonb) to authenticated;

comment on table public.ss_events is '0130 secret santa';
