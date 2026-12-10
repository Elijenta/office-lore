-- =================================================================
-- 0133 — 🎅 Secret Santa: de eerste echte cadeaus voor de Personal Gift Box
--
--   * 3 boeketten in een vaas  (zomer, herfst, lente)   -> kamerdecoratie voor in Mijn Huisje
--   * 3 bieren met glas        (Cornet, Chimay Blauw, St. Bernardus Abt 12)
--   * 3 decoratiestukken       (eucalyptuskaarsen, bronzen sculptuur, judaspenningen in vaas)   -> bureaudecoratie
--   * 3 tafellampen            (gouden booglamp, houten lamp met linnen kap, varenlamp)         -> kamerdecoratie
--   * 3 sneeuwbollen           (proosten met donker bier, knus bij de haard, armpje drukken)    -> bureaudecoratie
--
-- Het zijn gewone "vondsten" van Mijn Huisje (house_items / user_house_items): de ontvanger kan ze zetten waar hij wil
-- (Mijn Huisje > Inrichten > Spullen > Andere decoratie). Ze zitten in een eigen pool 'secretsanta' die nooit gedropt wordt
-- door quests (inactief, kans 0): ze komen enkel uit een kerstpakket.
--
-- De afbeeldingen staan in huisje/art/ (vaas1-3.webp, bier1-3.webp).
-- De placeholder-cadeaus uit 0131 blijven staan; zet ze op is_active = false zodra je er klaar mee bent:
--   update public.ss_gifts set is_active = false where id in (select id from public.ss_gifts where inventory_ref is null);
--
-- Vereist 0107 (house_items) en 0131. Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

do $$
begin
  if to_regclass('public.house_items') is null or to_regclass('public.ss_gifts') is null then
    raise exception 'Draai eerst 0107_huisje_vondsten.sql en 0131_secret_santa_gifts.sql.';
  end if;
end $$;

insert into public.house_pools (pool, chance, pity_after, sort_order, is_active)
values ('secretsanta', 0, 9999, 99, false)
on conflict (pool) do nothing;

insert into public.house_items (id, pool, name) values
  ('vaas1', 'secretsanta', 'Zomerboeket'),
  ('vaas2', 'secretsanta', 'Herfstboeket'),
  ('vaas3', 'secretsanta', 'Lenteboeket'),
  ('bier1', 'secretsanta', 'Cornet Oaked Blond'),
  ('bier2', 'secretsanta', 'Chimay Blauw'),
  ('bier3', 'secretsanta', 'St. Bernardus Abt 12'),
  ('sdecor1', 'secretsanta', 'Eucalyptuskaarsen'),
  ('sdecor2', 'secretsanta', 'Bronzen sculptuur'),
  ('sdecor3', 'secretsanta', 'Judaspenningen in vaas'),
  ('slamp1', 'secretsanta', 'Gouden booglamp'),
  ('slamp2', 'secretsanta', 'Houten tafellamp'),
  ('slamp3', 'secretsanta', 'Varenlamp'),
  ('ssnow1', 'secretsanta', 'Sneeuwbol: Proost!'),
  ('ssnow2', 'secretsanta', 'Sneeuwbol: Gezellig thuis'),
  ('ssnow3', 'secretsanta', 'Sneeuwbol: Armpje drukken')
on conflict (id) do update set name = excluded.name;

insert into public.ss_gifts (id, name, description, image_path, emoji, category, rarity, inventory_kind, inventory_ref, sort) values
  ('ss26_vaas1', 'Zomerboeket',  'Zonnebloemen en roze cosmea in een crèmekleurige vaas.', 'huisje/art/vaas1.webp', '💐', 'room_decor', 'common', 'house_item', 'vaas1', -60),
  ('ss26_vaas2', 'Herfstboeket', 'Dahlia''s, korenaren en herfstblad in een terracotta vaas.', 'huisje/art/vaas2.webp', '🍂', 'room_decor', 'common', 'house_item', 'vaas2', -50),
  ('ss26_vaas3', 'Lenteboeket',  'Tulpen, narcissen en bloesem in een groen vaasje.', 'huisje/art/vaas3.webp', '🌷', 'room_decor', 'common', 'house_item', 'vaas3', -40),
  ('ss26_bier1', 'Cornet Oaked Blond',  'Fles en glas van de eikenhoutgerijpte blonde.', 'huisje/art/bier1.webp', '🍺', 'room_decor', 'rare', 'house_item', 'bier1', -30),
  ('ss26_bier2', 'Chimay Blauw',        'Fles en glas van de klassieke trappist.', 'huisje/art/bier2.webp', '🍺', 'room_decor', 'rare', 'house_item', 'bier2', -20),
  ('ss26_bier3', 'St. Bernardus Abt 12', 'Fles en glas van de donkere abdijklassieker.', 'huisje/art/bier3.webp', '🍺', 'room_decor', 'rare', 'house_item', 'bier3', -10),
  ('ss26_sdecor1', 'Eucalyptuskaarsen', 'Drie kaarsen op een houten schaal met eucalyptus en kiezels.', 'huisje/art/sdecor1.webp', '🕯️', 'desk_decor', 'common', 'house_item', 'sdecor1', -9),
  ('ss26_sdecor2', 'Bronzen sculptuur', 'Twee verstrengelde figuren in brons op een houten sokkel.', 'huisje/art/sdecor2.webp', '🗿', 'desk_decor', 'epic', 'house_item', 'sdecor2', -8),
  ('ss26_sdecor3', 'Judaspenningen in vaas', 'Gedroogde judaspenningen en eucalyptus in een geribbelde vaas.', 'huisje/art/sdecor3.webp', '🌿', 'desk_decor', 'rare', 'house_item', 'sdecor3', -7),
  ('ss26_slamp1', 'Gouden booglamp', 'Een messing boog met een zachte opaalbol op een notenhouten voet.', 'huisje/art/slamp1.webp', '💡', 'room_decor', 'rare', 'house_item', 'slamp1', -6),
  ('ss26_slamp2', 'Houten tafellamp', 'Gedraaide eikenhouten voet met een linnen kap.', 'huisje/art/slamp2.webp', '💡', 'room_decor', 'common', 'house_item', 'slamp2', -5),
  ('ss26_slamp3', 'Varenlamp', 'Groene keramische voet met reliëfblaadjes en een kap met varens.', 'huisje/art/slamp3.webp', '💡', 'room_decor', 'rare', 'house_item', 'slamp3', -4),
  ('ss26_ssnow1', 'Sneeuwbol: Proost!', 'Drie vrienden klinken met donker bier op een terras, in een glazen sneeuwbol.', 'huisje/art/ssnow1.webp', '🔮', 'desk_decor', 'epic', 'house_item', 'ssnow1', 0),
  ('ss26_ssnow2', 'Sneeuwbol: Gezellig thuis', 'Samen onder een dikke deken bij de open haard, in een glazen sneeuwbol.', 'huisje/art/ssnow2.webp', '🔮', 'desk_decor', 'epic', 'house_item', 'ssnow2', 0),
  ('ss26_ssnow3', 'Sneeuwbol: Armpje drukken', 'De stoerste strijd van de avond, met een luid aanmoedigend publiek, in een glazen sneeuwbol.', 'huisje/art/ssnow3.webp', '🔮', 'desk_decor', 'epic', 'house_item', 'ssnow3', 0)
on conflict (id) do update set name = excluded.name, description = excluded.description, image_path = excluded.image_path,
  emoji = excluded.emoji, category = excluded.category, rarity = excluded.rarity, inventory_kind = excluded.inventory_kind, inventory_ref = excluded.inventory_ref, sort = excluded.sort;
