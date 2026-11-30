-- =================================================================
-- 0105 — Groepsfoto in een kader voor iedereen op 1 december
--
-- Wie het deurtje van 1 december opent, krijgt naast wat er achter zit ook de groepsfoto in de doos
-- in het hoekje, om de start te vieren. Wie het deurtje al opende voor dit bestand liep, krijgt ze ook.
-- Dit bestand bevat ook het kerstbed van 0104.
--
-- Vereist 0100 en 0103. Additief + idempotent: mag opnieuw. Draai je later 0100, 0103 of 0104 opnieuw,
-- voer dan ook dit bestand weer uit.
-- =================================================================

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
                 union all
                 select b.user_id, 'bed', 10, b.opened_at from public.xmas_advent_doors b where b.day = 10   -- het kerstbed
                 union all
                 select f.user_id, 'frame', 1, f.opened_at from public.xmas_advent_doors f where f.day = 1     -- de groepsfoto
               ) t), '[]'::jsonb)
  );
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.get_advent() from public, anon;
grant execute on function public.get_advent() to authenticated;
