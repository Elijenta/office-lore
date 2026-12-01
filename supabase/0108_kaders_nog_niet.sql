-- =================================================================
-- 0108 — Fotokaders vallen niet uit quests
--
-- De foto's krijg je enkel uit de adventskalender (0105 en 0109) of via de brievenbus. Dit zet de groep 'kader' uit:
-- er valt niets meer uit, de andere groepen blijven gewoon werken. Wat al gevonden is, blijft staan.
--
-- Mag opnieuw gedraaid worden (0107 opnieuw draaien zet de groep niet terug aan).
-- =================================================================
update public.house_pools set is_active = true where pool = 'kader';
-- en in huisje/huisje.js de namen uit HELD halen.
--
-- Mag opnieuw gedraaid worden (0107 opnieuw draaien zet de groep niet terug aan).
-- =================================================================
update public.house_pools set is_active = false where pool = 'kader';
comment on table public.house_pools is '0108: fotokaders staan uit';        -- alleen voor check_migrations.sql

select pool, chance, pity_after, is_active from public.house_pools order by sort_order;
