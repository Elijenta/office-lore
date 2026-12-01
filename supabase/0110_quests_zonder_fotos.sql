-- =================================================================
-- 0110 — Quest Board: geen fotoquests meer, vaker tekenen / emoji / decreet, een leukere quiz
--
--  * Office Safari, The Photographer en Tiny Quest worden niet meer uitgedeeld.
--  * Elke dag zit er bij je 3 persoonlijke quests precies 1 favoriet: Draw This (2 op 5 dagen),
--    Emoji Lore of Royal Decree (elk 3 op 10), liefst niet dezelfde als gisteren.
--  * De groepsquest "Daily Chaos" (met fotoopdrachten) wordt "Decree Showdown". Die en Emoji Showdown
--    komen dubbel zo vaak als de andere.
--  * 18 nieuwe onderwerpen voor decreten.
--  * De Lore Quiz heeft nog hoogstens 1 "hoeveel zijn er"-vraag; de andere gaan over brouwerijen,
--    bierstijlen, sterkte, wie wat het hoogst scoorde, wie een gedicht schreef en wie een bijnaam bedacht.
--
-- Wat vandaag al uitgedeeld is blijft staan; alles geldt vanaf de volgende quests.
-- Vereist 0052. Additief + idempotent: mag opnieuw. Draai je later 0049, 0050, 0051 of 0052 opnieuw,
-- voer dan ook dit bestand weer uit.
-- =================================================================

alter table public.challenge_definitions add column if not exists pick_weight numeric not null default 1 check (pick_weight > 0);
alter table public.challenge_definitions add column if not exists is_favourite boolean not null default false;

update public.challenge_definitions set is_active = false where id in ('pd_office_safari', 'pd_the_photographer', 'pd_tiny_quest');
update public.chaos_prompts set is_active = false where kind in ('safari', 'photographer', 'tiny_quest');

update public.challenge_definitions set is_favourite = true, pick_weight = 4 where id = 'pd_draw_this';
update public.challenge_definitions set is_favourite = true, pick_weight = 2 where id in ('pd_emoji_lore', 'pd_royal_decree');
update public.challenge_definitions set pick_weight = 2 where id in ('gd_emoji_showdown', 'gd_daily_chaos');
update public.challenge_definitions set title = 'Decree Showdown', icon = '👑',
  description = 'Everyone writes a royal decree on the same topic. Vote for the funniest.' where id = 'gd_daily_chaos';

insert into public.chaos_prompts (kind, text)
select 'decree_topic', 'Decree about: ' || t from unnest(array[
  'Monday mornings', 'the office plant', 'headphones', 'the microwave', 'snacks', 'the weekend', 'the Tripel', 'who buys the next round',
  'Christmas sweaters', 'nicknames', 'the Abt Lord', 'lunch breaks', 'the thermostat', 'out-of-office messages', 'socks', 'birthday cake',
  'karaoke', 'umbrellas']) t
on conflict (kind, text) do nothing;

-- een gewogen maar vaste volgorde: hoe zwaarder, hoe vaker vooraan; dezelfde sleutel geeft altijd dezelfde uitkomst
create or replace function public._weighted_key(p_seed text, p_weight numeric)
returns double precision as $$
  select -ln(((('x' || substr(md5(p_seed), 1, 8))::bit(32)::bigint) + 1) / 4294967297.0::double precision) / greatest(p_weight, 0.001)::double precision;
$$ language sql immutable;

create or replace function public._pick_personal_dailies(p_user uuid, p_key text, p_prev_key text, p_lord uuid, p_missing int)
returns text[] as $$
declare
  v_list jsonb;
  v_chosen text[] := '{}';
  v_cats text[];
  v_hard int;
  v_has_fav boolean;
  v_fav record;
  el jsonb;
  v_pass int;
begin
  -- what the user already has today (generation can be partial)
  select coalesce(array_agg(a.category), '{}'), count(*) filter (where a.difficulty = 'hard'), coalesce(bool_or(d.is_favourite), false)
    into v_cats, v_hard, v_has_fav
    from public.challenge_assignments a join public.challenge_definitions d on d.id = a.definition_id
    where a.app_id = 'officelore' and a.user_id = p_user and a.type = 'personal_daily' and a.period_key = p_key;

  -- every definition that is assignable right now; yesterday's last, then a stable per-user shuffle
  select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'cat', d.category, 'diff', d.difficulty, 'fav', d.is_favourite)
           order by (exists (select 1 from public.challenge_assignments y
                             where y.app_id = 'officelore' and y.user_id = p_user and y.period_key = p_prev_key and y.definition_id = d.id)),
                    md5(d.id || p_user::text || p_key)), '[]'::jsonb)
    into v_list
    from public.challenge_definitions d
    where d.app_id = 'officelore' and d.is_active and d.type = 'personal_daily'
      and (d.audience = 'everyone'
           or (d.audience = 'non_lord' and p_user is distinct from p_lord)
           or (d.audience = 'lord' and p_user is not distinct from p_lord))
      and public._challenge_available(d, p_user)
      and not exists (select 1 from public.challenge_assignments x
                      where x.app_id = 'officelore' and x.user_id = p_user and x.period_key = p_key and x.definition_id = d.id);

  -- first: one favourite a day, weighted, preferably not yesterday's. It does not use up the Chaos category.
  if p_missing > 0 and not v_has_fav then
    select d.id, d.difficulty into v_fav
      from jsonb_array_elements(v_list) e join public.challenge_definitions d on d.id = e.value->>'id'
      where d.is_favourite and not (d.difficulty = 'hard' and v_hard >= 1)
      order by (exists (select 1 from public.challenge_assignments y
                        where y.app_id = 'officelore' and y.user_id = p_user and y.period_key = p_prev_key and y.definition_id = d.id)),
               public._weighted_key(d.id || p_user::text || p_key, d.pick_weight)
      limit 1;
    if found then
      v_chosen := v_chosen || v_fav.id;
      if v_fav.difficulty = 'hard' then v_hard := v_hard + 1; end if;
    end if;
  end if;

  for v_pass in 1..3 loop
    for el in select * from jsonb_array_elements(v_list) loop
      exit when cardinality(v_chosen) >= p_missing;
      continue when (el->>'id') = any (v_chosen);
      if v_pass < 3 and (el->>'fav')::boolean then continue; end if;                                                       -- a second favourite only if nothing else is left
      if v_pass = 1 and ((el->>'cat') = any (v_cats) or ((el->>'diff') = 'hard' and v_hard >= 1)) then continue; end if;   -- strict: new category, one hard at most
      if v_pass = 2 and ((el->>'diff') = 'hard' and v_hard >= 1) then continue; end if;                                    -- relax the category rule
      v_chosen := v_chosen || (el->>'id');
      v_cats := v_cats || (el->>'cat');
      if (el->>'diff') = 'hard' then v_hard := v_hard + 1; end if;
    end loop;
  end loop;
  return v_chosen;
end;
$$ language plpgsql stable security definer set search_path = public;

-- as in 0052; the only change: the Group Daily is drawn by weight
create or replace function public._ensure_challenge_assignments_for(p_user uuid, p_at timestamptz)
returns int as $$
declare
  v_tz text := public._challenge_tz();
  v_local timestamp := p_at at time zone v_tz;
  v_day_start timestamptz := date_trunc('day', v_local) at time zone v_tz;
  v_day_end timestamptz := (date_trunc('day', v_local) + interval '1 day') at time zone v_tz;
  v_wk_start timestamptz := date_trunc('week', v_local) at time zone v_tz;
  v_wk_end timestamptz := (date_trunc('week', v_local) + interval '7 days') at time zone v_tz;
  v_day_key text := to_char(v_local, 'YYYY-MM-DD');
  v_prev_key text := to_char(v_local - interval '1 day', 'YYYY-MM-DD');
  v_wk_key text := to_char(v_local, 'IYYY-"W"IW');
  v_prev_wk_key text := to_char(v_local - interval '7 days', 'IYYY-"W"IW');
  v_lord uuid := (select user_id from public.abt_reigns where ended_at is null limit 1);
  v_type text;
  v_key text; v_from timestamptz; v_to timestamptz;
  v_owner uuid;
  v_have int; v_want int; v_created int := 0; v_n int;
  v_ids text[];
begin
  if not exists (select 1 from public.app_memberships m where m.user_id = p_user and m.app_id = 'officelore' and m.is_active) then
    return 0;
  end if;
  perform pg_advisory_xact_lock(hashtext('challenge_gen:' || p_user::text));

  update public.challenge_assignments set status = 'expired'
    where app_id = 'officelore' and status = 'active' and expires_at <= p_at and (user_id = p_user or user_id is null);

  foreach v_type in array array['personal_daily', 'group_daily', 'personal_weekly', 'group_weekly', 'rebellion'] loop
    if v_type in ('personal_daily', 'group_daily') then v_key := v_day_key; v_from := v_day_start; v_to := v_day_end;
    else v_key := v_wk_key; v_from := v_wk_start; v_to := v_wk_end; end if;
    v_owner := case when v_type in ('group_daily', 'group_weekly') then null else p_user end;
    v_want := public._challenge_slots(v_type);
    if v_owner is null then perform pg_advisory_xact_lock(hashtext('challenge_group:' || v_type || ':' || v_key)); end if;

    select count(*) into v_have from public.challenge_assignments
      where app_id = 'officelore' and type = v_type and period_key = v_key and user_id is not distinct from v_owner;
    continue when v_have >= v_want;

    if v_type = 'personal_daily' then
      v_ids := public._pick_personal_dailies(p_user, v_key, v_prev_key, v_lord, v_want - v_have);
    elsif v_type = 'personal_weekly' then
      v_ids := public._pick_personal_weeklies(p_user, v_key, v_prev_wk_key, v_lord);
    else
      select coalesce(array_agg(x.id), '{}') into v_ids from (
        select d.id from public.challenge_definitions d
        where d.app_id = 'officelore' and d.is_active and d.type = v_type
          and (d.audience = 'everyone'
               or (d.audience = 'non_lord' and p_user is distinct from v_lord)
               or (d.audience = 'lord' and p_user is not distinct from v_lord))
          and public._challenge_available(d, p_user)
          and not exists (select 1 from public.challenge_assignments x2
                          where x2.app_id = 'officelore' and x2.definition_id = d.id and x2.period_key = v_key and x2.user_id is not distinct from v_owner)
        order by (v_type = 'group_daily' and exists (select 1 from public.challenge_assignments y
                         where y.app_id = 'officelore' and y.definition_id = d.id and y.user_id is null and y.period_key = v_prev_key)),     -- not the same Group Daily two days in a row
                 case when v_type = 'group_daily' then public._weighted_key(d.id || v_key, d.pick_weight) end,
                 md5(d.id || coalesce(v_owner::text, 'group') || v_key)
        limit v_want - v_have) x;
    end if;
    continue when cardinality(v_ids) = 0;

    select count(public._new_assignment(d, v_owner, p_user, v_key, v_from, v_to)) into v_n
      from public.challenge_definitions d where d.id = any (v_ids);
    v_created := v_created + v_n;
  end loop;
  return v_created;
end;
$$ language plpgsql security definer set search_path = public;

-- is one of the telling words of `p_hint` already in `p_name`? Then the question would answer itself.
create or replace function public._gq_gives_away(p_name text, p_hint text)
returns boolean as $$
  select exists (select 1 from regexp_split_to_table(lower(p_hint), '[^[:alnum:]]+') w where length(w) >= 4 and position(w in lower(p_name)) > 0);
$$ language sql immutable;

-- 5 questions: two about who is who, two of a changing kind, and one "how many"
create or replace function public._group_quiz(p_key text, out questions jsonb, out answers jsonb) as $$
declare
  n1 record; n2 record; q record; r record;
  v_items jsonb := '[]'::jsonb; v_ans jsonb := '[]'::jsonb;
  v_kind text; v_pool text[];
  v_item jsonb; v_right int;
begin
  select nickname, btrim(person_real_name) as person into n1
    from public.nicknames where status = 'Actief' and btrim(person_real_name) <> '' order by md5(id::text || p_key || '1') limit 1;
  select * into r from public._gq_item('Who is known as “' || n1.nickname || '”?', n1.person,
    (select array_agg(distinct btrim(person_real_name)) from public.nicknames where status = 'Actief' and btrim(person_real_name) <> ''), p_key || 'q1');
  v_items := v_items || r.item; v_ans := v_ans || to_jsonb(r.ans);

  select nickname, btrim(person_real_name) as person into n2
    from public.nicknames where status = 'Actief' and btrim(person_real_name) <> '' and btrim(person_real_name) <> n1.person order by md5(id::text || p_key || '2') limit 1;
  select * into r from public._gq_item('Which nickname belongs to ' || n2.person || '?', n2.nickname,
    (select array_agg(nickname) from public.nicknames where status = 'Actief' and btrim(person_real_name) <> n2.person), p_key || 'q2');
  v_items := v_items || r.item; v_ans := v_ans || to_jsonb(r.ans);

  for v_kind in select k from unnest(array['brewery', 'style', 'strong', 'favourite', 'poet', 'inventor']) k order by md5(k || p_key) loop
    exit when jsonb_array_length(v_items) >= 4;
    v_item := null; v_right := null;
    if v_kind = 'brewery' then
      v_pool := array(select distinct btrim(brewery) from public.beers where coalesce(btrim(brewery), '') <> '');
      select name, btrim(brewery) as answer into q from public.beers
        where coalesce(btrim(brewery), '') <> '' and not public._gq_gives_away(name, brewery) order by md5(id::text || p_key || 'brew') limit 1;
      if found and cardinality(v_pool) >= 4 then
        select item, ans into v_item, v_right from public._gq_item('Which brewery makes “' || q.name || '”?', q.answer, v_pool, p_key || v_kind);
      end if;
    elsif v_kind = 'style' then
      v_pool := array(select distinct btrim(beer_style) from public.beers where coalesce(btrim(beer_style), '') <> '');
      select name, btrim(beer_style) as answer into q from public.beers
        where coalesce(btrim(beer_style), '') <> '' and not public._gq_gives_away(name, beer_style) order by md5(id::text || p_key || 'style') limit 1;
      if found and cardinality(v_pool) >= 4 then
        select item, ans into v_item, v_right from public._gq_item('What style is “' || q.name || '”?', q.answer, v_pool, p_key || v_kind);
      end if;
    elsif v_kind = 'strong' then
      -- four beers with four different strengths; the strongest is the answer
      select array_agg(t.name order by t.alcohol_percentage desc) into v_pool from (
        select u.name, u.alcohol_percentage from (
          select distinct on (alcohol_percentage) name, alcohol_percentage from public.beers where alcohol_percentage is not null
          order by alcohol_percentage, md5(id::text || p_key || 'abv')) u
        order by md5(u.name || p_key || 'four') limit 4) t;
      if coalesce(cardinality(v_pool), 0) = 4 then
        select item, ans into v_item, v_right from public._gq_item('Which of these beers is the strongest?', v_pool[1], v_pool, p_key || v_kind);
      end if;
    elsif v_kind = 'favourite' then
      -- somebody who rated at least four beers and has one clear number one
      with best as (select user_id, beer_id, max(rating) as rating from public.beer_ratings where rating is not null group by user_id, beer_id),
           top as (select user_id, max(rating) as rating from best group by user_id having count(*) >= 4)
      select t.user_id, b.name as answer, p.display_name into q
        from top t join best x on x.user_id = t.user_id and x.rating = t.rating join public.beers b on b.id = x.beer_id join public.profiles p on p.id = t.user_id
        where (select count(*) from best y where y.user_id = t.user_id and y.rating = t.rating) = 1
        order by md5(t.user_id::text || p_key || 'fav') limit 1;
      if found then
        v_pool := array(select distinct b.name from public.beer_ratings br join public.beers b on b.id = br.beer_id where br.user_id = q.user_id and br.rating is not null);
        select item, ans into v_item, v_right from public._gq_item('Which of these beers did ' || q.display_name || ' rate highest?', q.answer, v_pool, p_key || v_kind);
      end if;
    elsif v_kind = 'poet' then
      v_pool := array(select distinct p.display_name from public.poems m join public.profiles p on p.id = m.author_user_id);
      select m.title, p.display_name as answer into q from public.poems m join public.profiles p on p.id = m.author_user_id
        where coalesce(btrim(m.title), '') <> '' and m.created_at < now() - interval '2 days'
          and (select count(*) from public.poems o where lower(o.title) = lower(m.title)) = 1
        order by md5(m.id::text || p_key || 'poet') limit 1;
      if found and cardinality(v_pool) >= 3 then
        select item, ans into v_item, v_right from public._gq_item('Who wrote the poem “' || q.title || '”?', q.answer, v_pool, p_key || v_kind);
      end if;
    else
      v_pool := array(select distinct p.display_name from public.nicknames n join public.profiles p on p.id = n.created_by_user_id);
      select n.nickname, p.display_name as answer into q from public.nicknames n join public.profiles p on p.id = n.created_by_user_id
        where n.status = 'Actief' and n.nickname not in (n1.nickname, n2.nickname) order by md5(n.id::text || p_key || 'inv') limit 1;
      if found and cardinality(v_pool) >= 3 then
        select item, ans into v_item, v_right from public._gq_item('Who put the nickname “' || q.nickname || '” on the Wall?', q.answer, v_pool, p_key || v_kind);
      end if;
    end if;
    if v_item is not null and v_right is not null then v_items := v_items || v_item; v_ans := v_ans || to_jsonb(v_right); end if;
  end loop;

  -- one "how many" (a second or third only when there is too little to ask about otherwise)
  for v_kind in select k from unnest(array['nicknames', 'beers', 'poems']) k order by md5(k || p_key) loop
    exit when jsonb_array_length(v_items) >= 5;
    if v_kind = 'nicknames' then
      select * into r from public._gq_count('How many nicknames were on the Wall when today began?', (select count(*) from public.nicknames)::int, p_key || 'q3');
    elsif v_kind = 'beers' then
      select * into r from public._gq_count('How many beers were registered when today began?', (select count(*) from public.beers)::int, p_key || 'q4');
    else
      select * into r from public._gq_count('How many poems were on the Poetry Wall when today began?', (select count(*) from public.poems)::int, p_key || 'q5');
    end if;
    v_items := v_items || r.item; v_ans := v_ans || to_jsonb(r.ans);
  end loop;
  questions := v_items; answers := v_ans;
end;
$$ language plpgsql stable security definer set search_path = public;

revoke all on function public._weighted_key(text, numeric) from public, anon, authenticated;
revoke all on function public._gq_gives_away(text, text) from public, anon, authenticated;
revoke all on function public._pick_personal_dailies(uuid, text, text, uuid, int) from public, anon, authenticated;
revoke all on function public._ensure_challenge_assignments_for(uuid, timestamptz) from public, anon, authenticated;
revoke all on function public._group_quiz(text) from public, anon, authenticated;
