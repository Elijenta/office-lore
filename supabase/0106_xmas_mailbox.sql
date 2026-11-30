-- =================================================================
-- 0106 — De persoonlijke brievenbus (briefje van de Sint)
--
-- Wie op 6 of 7 december het cadeau van de Sint opent, krijgt er een persoonlijk briefje bij.
-- Dat blijft een week (7 dagen) in de eigen brievenbus staan; de brievenbus zelf blijft. Niemand anders kan het lezen:
-- de tabel is afgesloten en de functie geeft alleen het briefje bij je eigen cadeau terug.
--
-- De teksten staan bewust NIET in dit bestand (de repository en de website zijn hiervoor geen plek):
-- die voer je apart uit met  supabase/prive/sint_brieven.sql  (alleen op je eigen computer).
--
-- Vereist 0103. Additief + idempotent: mag opnieuw.
-- =================================================================

create table if not exists public.xmas_sint_letters (
  ref text primary key check (ref in ('gift_atti', 'gift_elien', 'gift_nick')),
  body text not null
);
alter table public.xmas_sint_letters enable row level security;
-- geen policies, en ook geen rechten: alleen de functie hieronder komt erbij
revoke all on table public.xmas_sint_letters from public, anon, authenticated;

create or replace function public.get_my_mail()
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_ref text;
  v_at timestamptz;
  v_body text;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select ref, claimed_at into v_ref, v_at from public.xmas_sint_gifts where user_id = v_user;
  if v_ref is null or now() >= v_at + interval '7 days' then return jsonb_build_object('letter', null); end if;
  select body into v_body from public.xmas_sint_letters where ref = v_ref;
  return jsonb_build_object('letter', v_body, 'until', v_at + interval '7 days');
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.get_my_mail() from public, anon;
grant execute on function public.get_my_mail() to authenticated;
