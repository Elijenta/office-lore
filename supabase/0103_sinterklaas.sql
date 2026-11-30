-- =================================================================
-- 0103 — Sinterklaas op de kerstmarkt
--
-- Op 6 december loopt de Sint over de kerstmarkt. Wie op hem tikt, krijgt het eigen cadeau:
--   Atti  : het gouden hoefijzer
--   Elien : het uithangbord "Hier woont gezelligheid"
--   Nicky : de veer met inktpot
-- 6 december 2026 is een zondag: wie het cadeau dan niet ophaalde, kan dat nog op maandag 7 december.
-- Het cadeau komt in de doos in je hoekje.
--
-- Vereist 0100. Additief + idempotent: mag opnieuw. Draai je later 0100 opnieuw, voer dan ook dit bestand weer uit.
-- =================================================================

create table if not exists public.xmas_sint_gifts (
  user_id uuid primary key references public.profiles(id),
  ref text not null check (ref in ('gift_atti', 'gift_elien', 'gift_nick')),
  claimed_at timestamptz not null default now()
);
alter table public.xmas_sint_gifts enable row level security;
-- geen policies: alles loopt via de functies

create or replace function public.claim_sint_gift()
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_date date := (now() at time zone 'Europe/Brussels')::date;
  v_name text;
  v_ref text;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select ref into v_ref from public.xmas_sint_gifts where user_id = v_user;
  if v_ref is not null then return jsonb_build_object('ok', true, 'ref', v_ref, 'again', true); end if;
  if v_date < date '2026-12-06' or v_date > date '2026-12-07' then return jsonb_build_object('ok', false, 'reason', 'closed'); end if;
  select lower(coalesce(display_name, '')) into v_name from public.profiles where id = v_user;
  v_ref := case when v_name like 'atti%' then 'gift_atti' when v_name like 'elien%' then 'gift_elien' when v_name like 'nick%' then 'gift_nick' end;
  if v_ref is null then return jsonb_build_object('ok', false, 'reason', 'no_gift'); end if;
  insert into public.xmas_sint_gifts (user_id, ref) values (v_user, v_ref) on conflict (user_id) do nothing;
  return jsonb_build_object('ok', true, 'ref', v_ref);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.claim_sint_gift() from public, anon;
grant execute on function public.claim_sint_gift() to authenticated;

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
    'sint', jsonb_build_object('claimed', exists (select 1 from public.xmas_sint_gifts where user_id = v_user)),
    'items', coalesce((select jsonb_agg(jsonb_build_object('user_id', t.user_id, 'ref', t.ref, 'day', t.day) order by t.at)
               from (
                 select p.user_id, p.ref, p.day, d.opened_at as at
                 from public.xmas_advent_doors d
                 join public.xmas_advent_plan p on p.user_id = d.user_id and p.day = d.day
                 where p.kind in ('item', 'welcome', 'letter')
                 union all
                 select g.user_id, g.ref, 6, g.claimed_at from public.xmas_sint_gifts g
               ) t), '[]'::jsonb)
  );
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.get_advent() from public, anon;
grant execute on function public.get_advent() to authenticated;
