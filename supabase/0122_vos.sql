-- =================================================================
-- 0122 — 🦊 De vos: een nieuwe pet + zijn outfits
--
--   * Nieuwe pet "Fox" (vos). Een gewone pet zoals Cat of Golden Retriever: hij doet mee met de normale pet-worp
--     (gewicht 1, dus even groot als de andere gewone pets) en komt in een Mystery Reward als common.
--   * Heb je de vos, dan kunnen zijn outfits droppen, uit dezelfde quests als de matchende outfits van de andere pets:
--       vos-beer-explore  Beer Trekker   (rare)  Beer-quests
--       vos-chaos         Chaos Wizard   (rare)  Chaos-quests
--       vos-poet          Poets Quill    (rare)  poëzie-quests
--       vos-quiz          Quiz Scholar   (rare)  quiz-quests
--     De bronnen en de pity worden gekopieerd van de outfits van de Cat / Golden Retriever, dus de juiste categorie.
--   * Afbeeldingen: art/pet-images/vos-*.webp (index.html heeft ze al).
--
-- Vereist 0078 (pets). Mag voor of na 0121 gedraaid worden. Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

insert into public.pet_species (id, name, hint, sort_order) values
  ('vos', 'Fox', 'A clever little fox.', 50)
on conflict (id) do update set name = excluded.name, hint = excluded.hint, sort_order = excluded.sort_order, is_active = true;

insert into public.pet_outfits (id, species_id, family, name, rarity, unlock_kind, sources, pity_after, hint, sort_order) values
  ('vos-standaard', 'vos', 'standaard', 'Classic', 'common', 'standard', '[]'::jsonb, null, 'Comes with your Fox.', 50)
on conflict (id) do update set species_id = excluded.species_id, family = excluded.family, name = excluded.name, rarity = excluded.rarity,
  unlock_kind = excluded.unlock_kind, sources = excluded.sources, pity_after = excluded.pity_after, hint = excluded.hint, sort_order = excluded.sort_order, is_active = true;

-- the outfits of the Fox: same quests and the same pity as the matching looks of the Cat / Golden Retriever
insert into public.pet_outfits (id, species_id, family, name, rarity, unlock_kind, sources, pity_after, hint, sort_order)
select 'vos-' || m.family, 'vos', m.family, o.name, o.rarity, 'random_drop', o.sources, o.pity_after, o.hint, m.sort_order
from (values
  ('beer-explore', 'kat-beer-explore', 122),
  ('chaos',        'kat-chaos',        132),
  ('poet',         'kat-poet',         142),
  ('quiz',         'golden-quiz',      152)
) as m(family, copy_of, sort_order)
join public.pet_outfits o on o.id = m.copy_of
on conflict (id) do update set species_id = excluded.species_id, family = excluded.family, name = excluded.name, rarity = excluded.rarity,
  unlock_kind = excluded.unlock_kind, sources = excluded.sources, pity_after = excluded.pity_after, hint = excluded.hint, sort_order = excluded.sort_order, is_active = true;
