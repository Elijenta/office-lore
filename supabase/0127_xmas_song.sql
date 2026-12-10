-- =================================================================
-- 0127 — 🎤 Raad het liedje (kerstspel op de kerstmarkt)
--
-- Elke dag 5 kerstliedjes die je raadt aan de hand van emoji en een omschrijving (zelfde 5 voor iedereen).
--   song : 2 juist = 1 kerstbal, 4 juist = 2, 5 juist = 3.   (telt mee zoals de andere spellen:
--          1 keer per dag, bij hoogstens 3 spellen per dag)
--
-- 🔥 Reeks: elke dag dat je met dit spel kerstballen haalt telt als een dag op rij.
--   3 dagen op rij = +1 bonuskerstbal, 5 dagen = +2, en daarna elke 7de dag (7, 14, 21, ...) = +3.
--   De bonus is een aparte rij (source 'songstreak'), telt dus niet mee voor de limiet van 3 spellen per dag.
--
-- De server bepaalt de kerstballen en de bonus; de liedjes zelf zitten in de app.
--
-- Vereist 0097, 0098 en 0101. Additief + idempotent: mag opnieuw gedraaid worden.
-- Draai je later 0098 of 0101 opnieuw, voer dan daarna dit bestand nog eens uit.
-- =================================================================

-- het klassement kent het nieuwe spel
alter table public.xmas_scores drop constraint if exists xmas_scores_game_check;
alter table public.xmas_scores add constraint xmas_scores_game_check
  check (game in ('snowball', 'beer', 'order', 'sleigh', 'catch', 'find', 'ice', 'chimney', 'stack', 'song'));

create or replace function public.submit_xmas_score(p_game text, p_score numeric)
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_max numeric;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  v_max := case p_game when 'snowball' then 200 when 'beer' then 100 when 'order' then 3 when 'sleigh' then 2000 when 'catch' then 1000
                       when 'find' then 3 when 'ice' then 9 when 'chimney' then 10 when 'stack' then 300 when 'song' then 5 end;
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

-- hoeveel dagen op rij je met dit spel kerstballen haalde (eindigend vandaag, of gisteren als je vandaag nog niet speelde)
create or replace function public._song_streak(p_user uuid)
returns int as $$
declare
  v_day date := (now() at time zone 'Europe/Brussels')::date;
  v_n int := 0;
begin
  if not exists (select 1 from public.xmas_baubles where user_id = p_user and source = 'game:song' and ref = v_day::text) then
    v_day := v_day - 1;
  end if;
  while exists (select 1 from public.xmas_baubles where user_id = p_user and source = 'game:song' and ref = v_day::text) loop
    v_n := v_n + 1;
    v_day := v_day - 1;
  end loop;
  return v_n;
end;
$$ language plpgsql stable security definer set search_path = public;
revoke all on function public._song_streak(uuid) from public, anon, authenticated;

create or replace function public.get_song_streak()
returns jsonb as $$
declare
  v_day text := ((now() at time zone 'Europe/Brussels')::date)::text;
begin
  if auth.uid() is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  return jsonb_build_object(
    'streak', public._song_streak(auth.uid()),
    'today', exists (select 1 from public.xmas_baubles where user_id = auth.uid() and source = 'game:song' and ref = v_day));
end;
$$ language plpgsql stable security definer set search_path = public;
revoke all on function public.get_song_streak() from public, anon;
grant execute on function public.get_song_streak() to authenticated;

-- kerstballen uit de spellen (kopie van de versie uit 0101, met 'song' en de reeksbonus)
create or replace function public.claim_xmas_game(p_game text, p_score numeric)
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_day date := (now() at time zone 'Europe/Brussels')::date;
  v_amount int;
  v_games int;
  v_streak int;
  v_bonus int := 0;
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
    when 'song'    then case when p_score >= 5 then 3 when p_score >= 4 then 2 when p_score >= 2 then 1 else 0 end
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

  if p_game = 'song' then
    v_streak := public._song_streak(v_user);
    v_bonus := case when v_streak = 3 then 1 when v_streak = 5 then 2 when v_streak >= 7 and v_streak % 7 = 0 then 3 else 0 end;
    if v_bonus > 0 then
      insert into public.xmas_baubles (user_id, amount, source, ref) values (v_user, v_bonus, 'songstreak', v_day::text);
    end if;
    return jsonb_build_object('ok', true, 'amount', v_amount, 'streak', v_streak, 'bonus', v_bonus);
  end if;
  return jsonb_build_object('ok', true, 'amount', v_amount);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.claim_xmas_game(text, numeric) from public, anon;
grant execute on function public.claim_xmas_game(text, numeric) to authenticated;
