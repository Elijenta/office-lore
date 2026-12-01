-- =================================================================
-- 0113 — Mijn Huisje: twee zeldzame vondsten
--
--  * de Rebellievlag (alleen uit Rebellion Quests)
--  * de Notenhouten tafel 'a-tafel7' en armstoel 'a-stoel7' (uit eender welke quest, maar met een lage kans)
--  * het Notenhouten dressoir 'd-laag10': gewoon erbij in de groep dressoirs van 0107 (15% per claim voor een van de 4)
--  * de Notenhouten vitrinekast 'd-buffet5': nog zeldzamer, 1% per claim, zeker na 120 claims
--
-- Een nieuwe groep 'rebellie' met 1 voorwerp: 'vlag1' (Rebellievlag).
-- Alleen een geclaimde Rebellion Quest (Seeds of Rebellion, The Pamphlet War, The Gathering Storm) kan hem laten vallen.
-- Je krijgt hoogstens 1 Rebellion Quest per week, dus 10% per claim en zeker na 12 claims (ongeveer 3 maanden).
-- De Notenhouten tafel (groep 'eettafel') en de Notenhouten armstoel (groep 'eetstoel'): elk 2% per claim, zeker na 80 claims (ongeveer 3 à 4 weken bij een normale speler).
-- Alle andere groepen blijven werken zoals in 0107: voor die groepen telt elke claim.
--
-- Vereist 0107. Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

alter table public.house_pools add column if not exists only_type text;     -- null = bij elke claim; anders enkel bij deze soort quest

insert into public.house_pools (pool, chance, pity_after, sort_order, only_type) values
  ('rebellie', 0.10, 12, 80, 'rebellion'),
  ('eettafel', 0.02, 80, 90, null),
  ('eetstoel', 0.02, 80, 100, null),
  ('vitrine', 0.01, 120, 110, null)
on conflict (pool) do update set chance = excluded.chance, pity_after = excluded.pity_after, sort_order = excluded.sort_order, only_type = excluded.only_type, is_active = true;

insert into public.house_items (id, pool, name) values
  ('vlag1', 'rebellie', 'Rebellievlag'),
  ('a-tafel7', 'eettafel', 'Notenhouten tafel'),
  ('a-stoel7', 'eetstoel', 'Notenhouten armstoel'),
  ('d-laag10', 'dressoir', 'Notenhouten dressoir'),
  ('d-buffet5', 'vitrine', 'Notenhouten vitrinekast')
on conflict (id) do update set pool = excluded.pool, name = excluded.name;

drop function if exists public._house_roll(uuid);
create or replace function public._house_roll(p_user uuid, p_type text default null)
returns void as $$
declare
  p public.house_pools;
  v_item text;
  v_miss int;
begin
  for p in select * from public.house_pools where is_active and (only_type is null or only_type = p_type) order by sort_order loop
    select i.id into v_item from public.house_items i
      where i.pool = p.pool and i.is_active
        and not exists (select 1 from public.user_house_items u where u.user_id = p_user and u.item_id = i.id)
      order by random() limit 1;
    continue when v_item is null;
    insert into public.house_pity (user_id, pool) values (p_user, p.pool) on conflict do nothing;
    select misses into v_miss from public.house_pity where user_id = p_user and pool = p.pool for update;
    if random() < p.chance or v_miss + 1 >= p.pity_after then
      insert into public.user_house_items (user_id, item_id) values (p_user, v_item) on conflict do nothing;
      update public.house_pity set misses = 0 where user_id = p_user and pool = p.pool;
    else
      update public.house_pity set misses = v_miss + 1 where user_id = p_user and pool = p.pool;
    end if;
  end loop;
end;
$$ language plpgsql security definer set search_path = public;

create or replace function public._house_on_claim()
returns trigger as $$
declare v_type text;
begin
  select a.type into v_type from public.challenge_assignments a where a.id = new.assignment_id and a.status in ('completed', 'claimed');
  if found then
    begin
      perform public._house_roll(new.user_id, v_type);
    exception when others then
      raise warning 'house finds skipped: %', sqlerrm;                     -- een vondst mag nooit een claim tegenhouden
    end;
  end if;
  return new;
end;
$$ language plpgsql security definer set search_path = public;

revoke all on function public._house_roll(uuid, text) from public, anon, authenticated;
revoke all on function public._house_on_claim() from public, anon, authenticated;
