-- =================================================================
-- 0101 — Drie spellen uit de adventskalender + het klassement van alle spellen
--
--   ice     : Glad ijs            (3 beurten, 0 tot 3 punten per beurt; 3 = 1 kerstbal, 5 = 2, 7 = 3)
--   chimney : Door de schoorsteen (10 pakjes; 3 raak = 1 kerstbal, 5 = 2, 7 = 3)
--   stack   : Pakjes stapelen     (hoogte van de toren; 6 = 1 kerstbal, 10 = 2, 14 = 3)
--
-- Ze vervangen de drie opdrachten van iedereen ('speel een kerstspelletje', 'schrijf een kerstgedicht',
-- 'drink een winterbiertje'). Achter het deurtje zit
-- het spel zelf: wie het deurtje opende, vindt het daarna bij de kerstspelletjes. De opdracht is 1 keer minstens
-- 1 kerstbal halen. De spellen tellen mee zoals de andere (1 keer per dag, bij hoogstens 3 spellen per dag).
--
-- Vereist 0098, 0099 en 0100. Additief + idempotent: mag opnieuw gedraaid worden.
-- Draai je later 0098, 0099 of 0100 opnieuw, voer dan daarna dit bestand nog eens uit.
-- =================================================================

-- plannen die al gemaakt zijn: de drie opdrachten omwisselen (alleen zolang het deurtje dicht is)
update public.xmas_advent_plan p
  set ref = case p.ref when 'game' then 'ice' when 'winterbeer' then 'chimney' else 'stack' end
  where p.kind = 'task' and p.shared and p.ref in ('game', 'winterbeer', 'poem')
    and not exists (select 1 from public.xmas_advent_doors d where d.user_id = p.user_id and d.day = p.day);

-- welke spellen je haalde (ook als er die dag geen kerstballen meer bij konden)
create table if not exists public.xmas_advent_played (
  user_id uuid not null references public.profiles(id),
  game text not null,
  played_at timestamptz not null default now()
);
alter table public.xmas_advent_played drop constraint if exists xmas_advent_played_game_check;
alter table public.xmas_advent_played add constraint xmas_advent_played_game_check check (game in ('ice', 'chimney', 'stack'));
create index if not exists xmas_advent_played_user on public.xmas_advent_played (user_id, game, played_at);
alter table public.xmas_advent_played enable row level security;
-- geen policies: alleen de functies hieronder lezen en schrijven

create or replace function public._advent_has_game(p_user uuid, p_game text)
returns boolean as $$
  select exists (
    select 1 from public.xmas_advent_doors d
    join public.xmas_advent_plan p on p.user_id = d.user_id and p.day = d.day
    where d.user_id = p_user and p.kind = 'task' and p.ref = p_game);
$$ language sql stable security definer set search_path = public;
revoke all on function public._advent_has_game(uuid, text) from public, anon, authenticated;

create or replace function public.advent_game_played(p_game text, p_score numeric)
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_date date := (now() at time zone 'Europe/Brussels')::date;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  if v_date < date '2026-12-01' or v_date > date '2027-01-06' then return jsonb_build_object('ok', false, 'reason', 'closed'); end if;
  if p_game not in ('ice', 'chimney', 'stack') then raise exception 'Unknown game %', p_game; end if;
  if not public._advent_has_game(v_user, p_game) then return jsonb_build_object('ok', false, 'reason', 'locked'); end if;
  if coalesce(p_score, 0) < (case p_game when 'stack' then 6 else 3 end) then return jsonb_build_object('ok', false, 'reason', 'none'); end if;
  if not exists (select 1 from public.xmas_advent_played where user_id = v_user and game = p_game and played_at > now() - interval '1 hour') then
    insert into public.xmas_advent_played (user_id, game) values (v_user, p_game);
  end if;
  return jsonb_build_object('ok', true);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.advent_game_played(text, numeric) from public, anon;
grant execute on function public.advent_game_played(text, numeric) to authenticated;

create or replace function public.claim_xmas_game(p_game text, p_score numeric)
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_day date := (now() at time zone 'Europe/Brussels')::date;
  v_amount int;
  v_games int;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  if v_day < date '2026-11-26' or v_day >= date '2027-01-16' then
    return jsonb_build_object('ok', false, 'reason', 'closed');
  end if;

  v_amount := case p_game
    when 'snowball' then case when p_score >= 20 then 3 when p_score >= 14 then 2 when p_score >= 8 then 1 else 0 end
    when 'beer'   then least(greatest(floor(p_score), 0), 3)::int
    when 'order'  then least(greatest(floor(p_score), 0), 3)::int
    when 'sleigh' then case when p_score >= 25 then 3 when p_score >= 15 then 2 when p_score >= 8 then 1 else 0 end
    when 'catch'  then case when p_score >= 35 then 3 when p_score >= 25 then 2 when p_score >= 15 then 1 else 0 end
    when 'find'   then least(greatest(floor(p_score), 0), 3)::int
    when 'ice'     then case when p_score >= 7 then 3 when p_score >= 5 then 2 when p_score >= 3 then 1 else 0 end
    when 'chimney' then case when p_score >= 7 then 3 when p_score >= 5 then 2 when p_score >= 3 then 1 else 0 end
    when 'stack'   then case when p_score >= 14 then 3 when p_score >= 10 then 2 when p_score >= 6 then 1 else 0 end
    else null
  end;
  if v_amount is null then raise exception 'Unknown game %', p_game; end if;
  if p_game in ('ice', 'chimney', 'stack') and not public._advent_has_game(v_user, p_game) then
    return jsonb_build_object('ok', false, 'reason', 'locked');
  end if;
  if v_amount = 0 then return jsonb_build_object('ok', false, 'reason', 'none'); end if;

  perform pg_advisory_xact_lock(hashtext('xmas_game:' || v_user::text));  -- twee tegelijk mag de limiet niet omzeilen
  if exists (select 1 from public.xmas_baubles where user_id = v_user and source = 'game:' || p_game and ref = v_day::text) then
    return jsonb_build_object('ok', false, 'reason', 'already');
  end if;
  select count(*) into v_games from public.xmas_baubles where user_id = v_user and source like 'game:%' and ref = v_day::text;
  if v_games >= 3 then return jsonb_build_object('ok', false, 'reason', 'limit'); end if;

  insert into public.xmas_baubles (user_id, amount, source, ref) values (v_user, v_amount, 'game:' || p_game, v_day::text);
  return jsonb_build_object('ok', true, 'amount', v_amount);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.claim_xmas_game(text, numeric) from public, anon;
grant execute on function public.claim_xmas_game(text, numeric) to authenticated;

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
      select t.ref, t.baubles, true as shared from (values ('ice', 3), ('stack', 4), ('chimney', 4)) as t(ref, baubles)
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
    when 'ice' then exists (select 1 from public.xmas_advent_played where user_id = v_user and game = 'ice' and played_at >= v_from)
    when 'chimney' then exists (select 1 from public.xmas_advent_played where user_id = v_user and game = 'chimney' and played_at >= v_from)
    when 'stack' then exists (select 1 from public.xmas_advent_played where user_id = v_user and game = 'stack' and played_at >= v_from)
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

-- =================================================================
-- Het klassement: ieders beste score per spel, voor iedereen zichtbaar.
-- 'estimated' = afgeleid uit de kerstballen die al verzameld waren (de echte score was minstens zo hoog).
-- Zodra iemand opnieuw speelt (of de app de beste score van dat toestel doorgeeft) komt de echte score erin.
-- =================================================================
create table if not exists public.xmas_scores (
  user_id uuid not null references public.profiles(id),
  game text not null check (game in ('snowball', 'beer', 'order', 'sleigh', 'catch', 'find', 'ice', 'chimney', 'stack')),
  score numeric not null check (score > 0),
  estimated boolean not null default false,
  achieved_at timestamptz not null default now(),
  primary key (user_id, game)
);
alter table public.xmas_scores enable row level security;
drop policy if exists "Xmas scores: read" on public.xmas_scores;
create policy "Xmas scores: read" on public.xmas_scores for select to authenticated using (public.is_app_member('officelore'));

create or replace function public.submit_xmas_score(p_game text, p_score numeric)
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_max numeric;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  v_max := case p_game when 'snowball' then 200 when 'beer' then 100 when 'order' then 3 when 'sleigh' then 2000 when 'catch' then 1000
                       when 'find' then 3 when 'ice' then 9 when 'chimney' then 10 when 'stack' then 300 end;
  if v_max is null then raise exception 'Unknown game %', p_game; end if;
  if p_score is null or p_score <= 0 or p_score > v_max then return jsonb_build_object('ok', false); end if;
  insert into public.xmas_scores as s (user_id, game, score) values (v_user, p_game, p_score)
    on conflict (user_id, game) do update set score = excluded.score, estimated = false, achieved_at = now()
    where excluded.score > s.score or (s.estimated and excluded.score >= s.score);
  return jsonb_build_object('ok', true);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.submit_xmas_score(text, numeric) from public, anon;
grant execute on function public.submit_xmas_score(text, numeric) to authenticated;

-- wat al gespeeld is: per persoon en spel de score die minstens nodig was voor de meeste kerstballen ooit
insert into public.xmas_scores (user_id, game, score, estimated, achieved_at)
select user_id, game,
       case game
         when 'snowball' then (array[8, 14, 20])[least(n, 3)]
         when 'sleigh'   then (array[8, 15, 25])[least(n, 3)]
         when 'catch'    then (array[15, 25, 35])[least(n, 3)]
         when 'beer'     then 95
         else least(n, 3)
       end,
       true, first_at
from (
  select b.user_id, substr(b.source, 6) as game, max(b.amount)::int as n,
         (array_agg(b.created_at order by b.amount desc, b.created_at))[1] as first_at
  from public.xmas_baubles b
  where b.source in ('game:snowball', 'game:beer', 'game:order', 'game:sleigh', 'game:catch', 'game:find') and b.amount > 0
  group by b.user_id, substr(b.source, 6)
) t
on conflict (user_id, game) do nothing;

-- =================================================================
-- Met de advent erbij verdien je meer kerstballen: Koninklijke Kerst vraagt er nu 200 (was 100).
-- Wie de outfit al heeft, houdt ze. (De levels van de kerstmarkt staan in de app zelf.)
-- =================================================================
update public.character_outfit_sets set hint = 'Verzamel zelf 200 kerstballen.' where id = 'kq2';

create or replace function public.get_xmas_extras()
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_day date := (now() at time zone 'Europe/Brussels')::date;
  v_open boolean;
  d public.xmas_poem_days;
  v_poem boolean; v_beer boolean; v_baubles int;
  v_new jsonb := '[]'::jsonb;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  v_open := v_day >= date '2026-11-26' and v_day < date '2027-01-16';
  if v_open then d := public._xmas_poem_day(v_day); end if;

  v_poem := exists (select 1 from public.xmas_poems where user_id = v_user);
  v_beer := exists (
    select 1 from public.beer_consumption c
    join public.winter_beers w on w.beer_id = c.beer_id
    where c.user_id = v_user and c.quantity > 0
      and (c.created_at at time zone 'Europe/Brussels')::date between date '2026-11-26' and date '2027-01-15');
  v_baubles := coalesce((select sum(amount) from public.xmas_baubles where user_id = v_user), 0);

  if v_open and v_poem and v_beer then
    insert into public.user_character_outfits (user_id, set_id, source) values (v_user, 'kq1', 'xmas') on conflict do nothing;
    if found then v_new := v_new || '"kq1"'::jsonb; end if;
  end if;
  if v_open and v_baubles >= 200 then
    insert into public.user_character_outfits (user_id, set_id, source) values (v_user, 'kq2', 'xmas') on conflict do nothing;
    if found then v_new := v_new || '"kq2"'::jsonb; end if;
  end if;

  return jsonb_build_object(
    'open', v_open,
    'today', case when v_open then jsonb_build_object('day', d.day, 'prompt', d.prompt, 'nickname', d.nickname_text, 'person', d.person_name) end,
    'poems', coalesce((select jsonb_agg(jsonb_build_object('poem_id', x.poem_id, 'user_id', x.user_id, 'day', x.day, 'nickname', pd.nickname_text) order by x.day desc)
                       from public.xmas_poems x join public.xmas_poem_days pd on pd.day = x.day), '[]'::jsonb),
    'quest', jsonb_build_object('poem', v_poem, 'beer', v_beer, 'baubles', v_baubles, 'need', 200),
    'new_outfits', v_new
  );
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.get_xmas_extras() from public, anon;
grant execute on function public.get_xmas_extras() to authenticated;
