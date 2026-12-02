-- =================================================================
-- 0114 — Mijn Huisje: het gotische bed en het donker lederen nachtkastje worden zeldzame vondsten
--
--  * Het gotische bed ('bed5') was een level-bed (level 8). Zijn plaats in de levels neemt het nieuwe 'Rood gebreid bed' over
--    (bed 8, level 8, geen database nodig); het gotische bed valt nu nog enkel uit quests: 2% per claim, zeker na 80 claims.
--  * Het donker lederen nachtkastje ('n-kast5') was gratis: nu een vondst, 3% per claim, zeker na 60 claims.
--  * Wie het gotische bed of het kastje nu al gebruikt in zijn huisje, krijgt het gewoon cadeau, zodat er niets verdwijnt.
--
-- Vereist 0107 en 0113. Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

insert into public.house_pools (pool, chance, pity_after, sort_order, only_type) values
  ('gotisch-bed', 0.02, 80, 120, null),
  ('gotisch-kast', 0.03, 60, 130, null)
on conflict (pool) do update set chance = excluded.chance, pity_after = excluded.pity_after, sort_order = excluded.sort_order, only_type = excluded.only_type, is_active = true;

insert into public.house_items (id, pool, name) values
  ('bed5', 'gotisch-bed', 'Gotisch bed'),
  ('n-kast5', 'gotisch-kast', 'Donker lederen kastje')
on conflict (id) do update set pool = excluded.pool, name = excluded.name;

-- wie ze al gebruikt, houdt ze
insert into public.user_house_items (user_id, item_id, seen)
select user_id, 'bed5', true from public.room_profiles where loadout #>> '{house,bed}' = '5'
on conflict do nothing;

insert into public.user_house_items (user_id, item_id, seen)
select user_id, 'n-kast5', true from public.room_profiles where loadout::text like '%"n-kast5"%'
on conflict do nothing;
