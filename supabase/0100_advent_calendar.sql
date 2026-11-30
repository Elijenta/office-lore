-- =================================================================
-- 0100 — De adventskalender (1 tot en met 24 december 2026)
--
-- Iedereen heeft een eigen kalender met 24 deurtjes, in een eigen volgorde.
--   14 verrassingen heeft iedereen (ongeveer 60%):
--      1 dec welkom (kerstsok), 6 dec Sinterklaas (chocoladeletter), 24 dec finale (kerstpyjama),
--      6 voorwerpen, 2 zakjes kerstballen en 3 opdrachten
--   10 verrassingen zijn alleen van jou (ongeveer 40%):
--      3 voorwerpen, 2 titels, 3 moppen en 2 opdrachten die niemand anders heeft
-- Alleen 1, 6 en 24 december liggen vast; opdrachten vallen altijd op een weekdag.
-- Op het einde heeft iedereen 50 kerstballen verdiend.
-- Gemiste deurtjes kan je openen en opdrachten afwerken tot en met 6 januari 2027.
--
-- Niemand kan zien wat er achter een dicht deurtje zit (ook niet via de database).
-- Vereist 0097, 0098 en 0099. Additief + idempotent: mag opnieuw.
-- =================================================================

-- het plan: wat zit er bij wie achter welk deurtje. Geen enkele policy: alleen de functies hieronder lezen dit.
create table if not exists public.xmas_advent_plan (
  user_id uuid not null references public.profiles(id),
  day int not null check (day between 1 and 24),
  kind text not null check (kind in ('welcome', 'letter', 'finale', 'item', 'baubles', 'task', 'title', 'joke')),
  ref text,
  baubles int not null default 0,
  shared boolean not null,
  primary key (user_id, day)
);
create table if not exists public.xmas_advent_doors (
  user_id uuid not null references public.profiles(id),
  day int not null check (day between 1 and 24),
  opened_at timestamptz not null default now(),
  done_at timestamptz,
  note text,                                   -- de mop (met de bijnaam) zoals die getoond is
  joke int,                                    -- het nummer van die mop, zodat niemand ze twee keer krijgt
  primary key (user_id, day)
);
alter table public.xmas_advent_plan enable row level security;
alter table public.xmas_advent_doors enable row level security;
drop policy if exists "Advent doors: read" on public.xmas_advent_doors;
-- geen policies op plan en doors: alles loopt via get_advent()

-- titels uit de kalender: een eigen soort, zodat ze nooit uit een Mystery Reward vallen
alter table public.character_titles drop constraint if exists character_titles_unlock_kind_check;
alter table public.character_titles add constraint character_titles_unlock_kind_check check (unlock_kind in ('claims', 'sweeps', 'boxes', 'drop', 'xmas'));
insert into public.character_titles (id, text, rarity, family, unlock_kind, hint, sort_order) values
  ('xa_elf',     'Opperelf',              'epic', 'Advent', 'xmas', 'Uit de adventskalender.', 300),
  ('xa_angel',   'Kerstengel',            'rare', 'Advent', 'xmas', 'Uit de adventskalender.', 301),
  ('xa_snow',    'Sneeuwmajesteit',       'epic', 'Advent', 'xmas', 'Uit de adventskalender.', 302),
  ('xa_deer',    'Rendierfluisteraar',    'rare', 'Advent', 'xmas', 'Uit de adventskalender.', 303),
  ('xa_cookie',  'Peperkoekbaas',         'rare', 'Advent', 'xmas', 'Uit de adventskalender.', 304),
  ('xa_jenever', 'Jeneverkenner',         'epic', 'Advent', 'xmas', 'Uit de adventskalender.', 305),
  ('xa_peak',    'Piek van de Boom',      'rare', 'Advent', 'xmas', 'Uit de adventskalender.', 306),
  ('xa_parcel',  'Pakjesbaron',           'rare', 'Advent', 'xmas', 'Uit de adventskalender.', 307),
  ('xa_cocoa',   'Chocomelkmeester',      'rare', 'Advent', 'xmas', 'Uit de adventskalender.', 308)
on conflict (id) do update set text = excluded.text, rarity = excluded.rarity, family = excluded.family, unlock_kind = excluded.unlock_kind,
  hint = excluded.hint, sort_order = excluded.sort_order, is_active = true;

-- de finale: een eigen outfit
insert into public.character_outfit_sets (id, name, hint, unlock_kind, sources, pity_after, sort_order) values
  ('ad1', 'Kerstpyjama', 'Open het laatste deurtje van de adventskalender.', 'first_completion', '[]', null, 220)
on conflict (id) do update set name = excluded.name, hint = excluded.hint, unlock_kind = excluded.unlock_kind, sources = excluded.sources,
  pity_after = excluded.pity_after, sort_order = excluded.sort_order, is_active = true;

-- plannen maken voor iedereen die er nog geen heeft
create or replace function public._advent_make_plans()
returns void as $$
declare
  v_items text[] := array['sled', 'cocoa', 'snowman', 'poinsettia', 'angel', 'gifts', 'train', 'skates', 'lantern', 'gluhwein', 'penguin', 'drum'];
  v_titles text[] := array['xa_elf', 'xa_angel', 'xa_snow', 'xa_deer', 'xa_cookie', 'xa_jenever', 'xa_peak', 'xa_parcel', 'xa_cocoa'];
  v_tasks text[] := array['lore', 'terrace', 'star', 'jenever', 'compliment', 'chocolate', 'carol', 'visit', 'treat', 'photo'];
  v_user uuid;
  v_task_days int[];
  v_free_days int[];
  v_day int;
  v_i int;
  r record;
begin
  perform pg_advisory_xact_lock(hashtext('advent_plans'));
  for v_user in
    select m.user_id from public.app_memberships m
    where m.app_id = 'officelore' and m.is_active
      and not exists (select 1 from public.xmas_advent_plan p where p.user_id = m.user_id)
    order by random()
  loop
    insert into public.xmas_advent_plan (user_id, day, kind, ref, baubles, shared) values
      (v_user, 1, 'welcome', 'sock', 2, true), (v_user, 6, 'letter', 'letter', 2, true), (v_user, 24, 'finale', 'ad1', 10, true);

    -- vijf weekdagen voor de opdrachten, de rest voor de andere verrassingen; alles door elkaar
    select array_agg(d order by random()) into v_task_days from generate_series(2, 23) d
      where d <> 6 and extract(isodow from make_date(2026, 12, d)) < 6;
    v_task_days := v_task_days[1:5];
    select array_agg(d order by random()) into v_free_days from generate_series(2, 23) d where d <> 6 and not d = any (v_task_days);

    -- opdrachten: 3 voor iedereen, 2 eigen (liefst die nog niemand anders heeft)
    v_i := 0;
    for r in
      select t.ref, t.baubles, true as shared from (values ('game', 3), ('poem', 4), ('winterbeer', 4)) as t(ref, baubles)
      union all
      (select x, 5, false from unnest(v_tasks) x
        order by (select count(*) from public.xmas_advent_plan p where p.kind = 'task' and p.ref = x), random() limit 2)
    loop
      v_i := v_i + 1;
      insert into public.xmas_advent_plan (user_id, day, kind, ref, baubles, shared) values (v_user, v_task_days[v_i], 'task', r.ref, r.baubles, r.shared);
    end loop;

    -- de 16 andere
    v_i := 0;
    for r in
      select * from (
        select 'item'::text as kind, x as ref, 0 as baubles, true as shared from unnest(array['globe', 'house', 'reindeer', 'candles', 'wreath', 'nutcracker']) x
        union all select 'baubles', null, 4, true
        union all select 'baubles', null, 5, true
        union all (select 'item', x, 0, false from unnest(v_items) x
                    order by (select count(*) from public.xmas_advent_plan p where p.kind = 'item' and p.ref = x), random() limit 3)
        union all (select 'title', x, 0, false from unnest(v_titles) x
                    order by (select count(*) from public.xmas_advent_plan p where p.kind = 'title' and p.ref = x), random() limit 2)
        union all select 'joke', null, 2, false from generate_series(1, 3)
      ) s order by random()
    loop
      v_i := v_i + 1;
      v_day := v_free_days[v_i];
      insert into public.xmas_advent_plan (user_id, day, kind, ref, baubles, shared) values (v_user, v_day, r.kind, r.ref, r.baubles, r.shared);
    end loop;
  end loop;
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public._advent_make_plans() from public, anon, authenticated;

-- een mop over een bijnaam die nog niemand achter een deurtje vond
create or replace function public._advent_joke(out joke_no int, out joke_text text)
as $$
declare
  v_jokes text[] := array[
    '{nick} vroeg de kerstman om geduld. De kerstman vroeg of dat ook volgende week mocht.',
    'Waarom mag {nick} de kerstboom niet versieren? Na drie ballen begint de pauze.',
    '{nick} gaat nooit gourmetten zonder plan. Het plan is: alle spek opeisen.',
    'De kerstman heeft {nick} op de lijst gezet. Welke lijst, wil hij niet zeggen.',
    '{nick} zei “eentje nog” op de kerstmarkt. Dat was in 2019.',
    'Rudolf heeft een rode neus. {nick} na het derde glaasje ook.',
    '{nick} pakt cadeaus zo goed in dat zelfs de postbode medelijden heeft.',
    'Wat doet {nick} als het sneeuwt? Eerst klagen, dan als eerste een sneeuwbal gooien.',
    '{nick} zingt zo mooi kerstliedjes dat de engel in de stal oordopjes vroeg.',
    'Het kerstdiner van {nick} was onvergetelijk. De brandweer weet het ook nog.',
    '{nick} gelooft nog in de kerstman, vooral rond de eindejaarspremie.',
    'Waarom staat {nick} onder de maretak? Daar is het wifi-signaal het best.',
    '{nick} heeft de kalkoen gevraagd hoe het ging. Die zweeg in alle talen.',
    'Een sneeuwman en {nick} lopen een café binnen. Alleen de sneeuwman vertrok op tijd.',
    '{nick} koopt cadeautjes ruim op voorhand: gemiddeld 24 minuten.',
    'De ezel in de stal kijkt koppig. Die heeft dat van {nick}.',
    '{nick} wilde een witte kerst en heeft de hele keuken onder de bloem gezet.',
    'Op de lijst van {nick} staat maar één wens: een vergadering minder.',
    '{nick} telt af tot Kerstmis in jeneverkes. We zitten voorlopig op voorsprong.',
    'De kerstlichtjes van {nick} knipperen niet. Dat is gewoon de zekering.',
    '{nick} bakt koekjes met veel liefde en weinig recept.',
    'Waarom wint {nick} nooit bij verstoppertje in december? Het rinkelt altijd ergens.'
  ];
  v_nick text;
begin
  select j.i::int, j.txt into joke_no, joke_text
    from unnest(v_jokes) with ordinality as j(txt, i)
    order by exists (select 1 from public.xmas_advent_doors x where x.joke = j.i), random()
    limit 1;
  select n.nickname into v_nick from public.nicknames n where n.status <> 'Gearchiveerd'
    order by exists (select 1 from public.xmas_advent_doors x where x.note is not null and position(n.nickname in x.note) > 0), random()
    limit 1;
  joke_text := replace(joke_text, '{nick}', coalesce(v_nick, 'iemand van ons'));
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public._advent_joke() from public, anon, authenticated;

-- alles voor het scherm: je deurtjes (inhoud alleen als ze open zijn), wie al ver zit, en ieders voorwerpen voor het hoekje
create or replace function public.get_advent()
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_date date := (now() at time zone 'Europe/Brussels')::date;
  v_today int;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  v_today := case when v_date < date '2026-12-01' or v_date > date '2027-01-06' then 0 else least(24, v_date - date '2026-11-30') end;
  perform public._advent_make_plans();
  return jsonb_build_object(
    'open', v_today > 0,
    'today', v_today,
    'doors', (select jsonb_agg(case when d.day is null then jsonb_build_object('day', p.day, 'opened', false)
                 else jsonb_build_object('day', p.day, 'opened', true, 'kind', p.kind, 'ref', p.ref, 'baubles', p.baubles, 'shared', p.shared,
                                         'done', d.done_at is not null, 'note', d.note) end order by p.day)
              from public.xmas_advent_plan p
              left join public.xmas_advent_doors d on d.user_id = p.user_id and d.day = p.day
              where p.user_id = v_user),
    'people', coalesce((select jsonb_agg(jsonb_build_object('user_id', t.user_id, 'count', t.n, 'today', t.today))
               from (select user_id, count(*)::int as n, bool_or(day = v_today) as today from public.xmas_advent_doors group by user_id) t), '[]'::jsonb),
    'items', coalesce((select jsonb_agg(jsonb_build_object('user_id', p.user_id, 'ref', p.ref, 'day', p.day) order by d.opened_at)
               from public.xmas_advent_doors d
               join public.xmas_advent_plan p on p.user_id = d.user_id and p.day = d.day
               where p.kind in ('item', 'welcome', 'letter')), '[]'::jsonb)
  );
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.get_advent() from public, anon;
grant execute on function public.get_advent() to authenticated;

create or replace function public.open_advent_door(p_day int)
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_date date := (now() at time zone 'Europe/Brussels')::date;
  p public.xmas_advent_plan;
  v_joke record;
  v_rows int;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  if v_date < date '2026-12-01' or v_date > date '2027-01-06' then return jsonb_build_object('ok', false, 'reason', 'closed'); end if;
  if p_day is null or p_day < 1 or p_day > 24 then raise exception 'Unknown door'; end if;
  if date '2026-11-30' + p_day > v_date then return jsonb_build_object('ok', false, 'reason', 'early'); end if;
  perform public._advent_make_plans();
  perform pg_advisory_xact_lock(hashtext('advent:' || v_user::text));
  select * into p from public.xmas_advent_plan where user_id = v_user and day = p_day;
  if not found then raise exception 'Unknown door'; end if;
  insert into public.xmas_advent_doors (user_id, day) values (v_user, p_day) on conflict do nothing;
  get diagnostics v_rows = row_count;
  if v_rows = 0 then return jsonb_build_object('ok', true, 'again', true); end if;

  if p.kind = 'joke' then
    select * into v_joke from public._advent_joke();
    update public.xmas_advent_doors set note = v_joke.joke_text, joke = v_joke.joke_no where user_id = v_user and day = p_day;
  elsif p.kind = 'title' then
    insert into public.user_character_titles (user_id, title_id, source) values (v_user, p.ref, 'advent') on conflict do nothing;
  elsif p.kind = 'finale' then
    insert into public.user_character_outfits (user_id, set_id, source) values (v_user, p.ref, 'advent') on conflict do nothing;
  end if;
  if p.kind <> 'task' and p.baubles > 0 then
    insert into public.xmas_baubles (user_id, amount, source, ref) values (v_user, p.baubles, 'advent', p_day::text)
      on conflict (user_id, source, ref) do nothing;
  end if;
  return jsonb_build_object('ok', true);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.open_advent_door(int) from public, anon;
grant execute on function public.open_advent_door(int) to authenticated;

-- een opdracht afwerken: waar het kan kijkt de database zelf of je het deed sinds je het deurtje opende
create or replace function public.complete_advent_task(p_day int)
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_date date := (now() at time zone 'Europe/Brussels')::date;
  p public.xmas_advent_plan;
  d public.xmas_advent_doors;
  v_from timestamptz;
  v_ok boolean;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  if v_date < date '2026-12-01' or v_date > date '2027-01-06' then return jsonb_build_object('ok', false, 'reason', 'closed'); end if;
  perform pg_advisory_xact_lock(hashtext('advent:' || v_user::text));
  select * into d from public.xmas_advent_doors where user_id = v_user and day = p_day;
  if not found then return jsonb_build_object('ok', false, 'reason', 'shut'); end if;
  select * into p from public.xmas_advent_plan where user_id = v_user and day = p_day;
  if p.kind <> 'task' then return jsonb_build_object('ok', false, 'reason', 'no_task'); end if;
  if d.done_at is not null then return jsonb_build_object('ok', false, 'reason', 'already'); end if;
  v_from := (date_trunc('day', d.opened_at at time zone 'Europe/Brussels')) at time zone 'Europe/Brussels';

  v_ok := case p.ref
    when 'game' then exists (select 1 from public.xmas_baubles where user_id = v_user and source like 'game:%' and created_at >= v_from)
    when 'poem' then exists (select 1 from public.xmas_poems x join public.poems q on q.id = x.poem_id where x.user_id = v_user and q.created_at >= v_from)
    when 'winterbeer' then exists (select 1 from public.beer_consumption c join public.winter_beers w on w.beer_id = c.beer_id
                                   where c.user_id = v_user and c.quantity > 0 and c.created_at >= v_from)
    when 'lore' then exists (select 1 from public.nicknames where created_by_user_id = v_user and created_at >= v_from)
                  or exists (select 1 from public.quotes where created_by_user_id = v_user and created_at >= v_from)
    when 'terrace' then exists (select 1 from public.terrace_events where created_by_user_id = v_user and created_at >= v_from)
    when 'star' then exists (select 1 from public.xmas_tree_votes where voter_id = v_user)
    else true                                            -- iets in het echte leven: op je erewoord
  end;
  if not v_ok then return jsonb_build_object('ok', false, 'reason', 'not_yet'); end if;

  update public.xmas_advent_doors set done_at = now() where user_id = v_user and day = p_day;
  insert into public.xmas_baubles (user_id, amount, source, ref) values (v_user, p.baubles, 'advent', p_day::text)
    on conflict (user_id, source, ref) do nothing;
  return jsonb_build_object('ok', true, 'amount', p.baubles);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.complete_advent_task(int) from public, anon;
grant execute on function public.complete_advent_task(int) to authenticated;
