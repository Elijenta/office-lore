-- =================================================================
-- 0134 — 🎅 Secret Santa: outfits in de Personal Gift Box, per lichaamstype van de ontvanger
--
--   * ss_gifts.for_body   'female' | 'male' | leeg (= voor iedereen): wie een cadeau mag KIEZEN voor zijn ontvanger hangt af van
--                         de basis van het personage van die ontvanger (Kleerkast > Basis), nooit van een vast gebruikers-id.
--   * 3 vrouwelijke outfits (outfit-f8: sf1 bloemenjurk, sf2 groene top met zwarte jeans, sf3 blazer met ballerina's)
--   * 3 mannelijke outfits  (outfit-m7: sm1 pak met rode das, sm2 crème overhemd, sm3 groene polo met cargobroek)
--
-- Het zijn gewone "outfit sets" (character_outfit_sets / user_character_outfits), maar met unlock_kind 'gift': ze komen enkel
-- uit een kerstpakket en staan niet als slotje in de kleerkast van wie ze nog niet heeft. De afbeeldingen zitten in index.html
-- (codes fsf1.. en msm1..), de previews voor de Gift Box in art/secret-santa/.
--
-- Vereist 0066 (outfit sets) en 0131. Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

do $$
begin
  if to_regclass('public.character_outfit_sets') is null or to_regclass('public.ss_gifts') is null then
    raise exception 'Draai eerst 0066_character_outfit_unlocks.sql en 0131_secret_santa_gifts.sql.';
  end if;
end $$;

alter table public.ss_gifts add column if not exists for_body text;
alter table public.ss_gifts drop constraint if exists ss_gifts_for_body_check;
alter table public.ss_gifts add constraint ss_gifts_for_body_check check (for_body is null or for_body in ('female', 'male'));

alter table public.character_outfit_sets drop constraint if exists character_outfit_sets_unlock_kind_check;
alter table public.character_outfit_sets add constraint character_outfit_sets_unlock_kind_check check (unlock_kind in ('first_completion', 'random_drop', 'gift'));

insert into public.character_outfit_sets (id, name, hint, unlock_kind, sources, pity_after, sort_order) values
  ('sf1', 'Bloemenjurk',        'Een cadeau uit een Secret Santa-pakket.', 'gift', '[]', null, 900),
  ('sf2', 'Casual groen',       'Een cadeau uit een Secret Santa-pakket.', 'gift', '[]', null, 910),
  ('sf3', 'Blazer en ballerina''s', 'Een cadeau uit een Secret Santa-pakket.', 'gift', '[]', null, 920),
  ('sm1', 'Pak met rode das',   'Een cadeau uit een Secret Santa-pakket.', 'gift', '[]', null, 930),
  ('sm2', 'Zomers overhemd',    'Een cadeau uit een Secret Santa-pakket.', 'gift', '[]', null, 940),
  ('sm3', 'Polo en cargobroek', 'Een cadeau uit een Secret Santa-pakket.', 'gift', '[]', null, 950)
on conflict (id) do update set name = excluded.name, hint = excluded.hint, unlock_kind = excluded.unlock_kind, sources = excluded.sources,
  pity_after = excluded.pity_after, sort_order = excluded.sort_order, is_active = true;

-- ---------- mag dit cadeau gekozen worden voor deze ontvanger? (nu ook: past het bij zijn personage?) ----------
create or replace function public._ss_gift_ok(g public.ss_gifts, p_event uuid, p_receiver uuid)
returns boolean as $$
  select g.is_active and (g.event_id is null or g.event_id = p_event)
     and (g.available_from is null or g.available_from <= now()) and (g.available_until is null or g.available_until > now())
     and (g.for_body is null or g.for_body = coalesce((select r.body_type from public.room_profiles r where r.user_id = p_receiver), 'male'))
     and not public._ss_owns(p_receiver, g.inventory_kind, g.inventory_ref);
$$ language sql stable security definer set search_path = public;
revoke all on function public._ss_gift_ok(public.ss_gifts, uuid, uuid) from public, anon, authenticated;

insert into public.ss_gifts (id, name, description, image_path, emoji, category, rarity, inventory_kind, inventory_ref, for_body, sort) values
  ('ss26_outfit_sf1', 'Bloemenjurk',            'Een rode zomerjurk met bloemetjes en sandalen.', 'art/secret-santa/outfit-sf1.webp', '👗', 'outfit', 'rare', 'outfit_set', 'sf1', 'female', -3),
  ('ss26_outfit_sf2', 'Casual groen',           'Een saliegroene top met zwarte jeans en witte sneakers.', 'art/secret-santa/outfit-sf2.webp', '👚', 'outfit', 'rare', 'outfit_set', 'sf2', 'female', -2),
  ('ss26_outfit_sf3', 'Blazer en ballerina''s', 'Een oudroze blazer met een marineblauwe broek.', 'art/secret-santa/outfit-sf3.webp', '🧥', 'outfit', 'rare', 'outfit_set', 'sf3', 'female', -1),
  ('ss26_outfit_sm1', 'Pak met rode das',       'Een donkerblauw pak met witte manchetten en een bordeauxrode das.', 'art/secret-santa/outfit-sm1.webp', '🤵', 'outfit', 'rare', 'outfit_set', 'sm1', 'male', -3),
  ('ss26_outfit_sm2', 'Zomers overhemd',        'Een crème overhemd met korte mouwen en een beige broek.', 'art/secret-santa/outfit-sm2.webp', '👔', 'outfit', 'rare', 'outfit_set', 'sm2', 'male', -2),
  ('ss26_outfit_sm3', 'Polo en cargobroek',     'Een groene polo met een zwarte cargobroek en witte sneakers.', 'art/secret-santa/outfit-sm3.webp', '👕', 'outfit', 'rare', 'outfit_set', 'sm3', 'male', -1)
on conflict (id) do update set name = excluded.name, description = excluded.description, image_path = excluded.image_path, emoji = excluded.emoji,
  category = excluded.category, rarity = excluded.rarity, inventory_kind = excluded.inventory_kind, inventory_ref = excluded.inventory_ref,
  for_body = excluded.for_body, sort = excluded.sort;

-- alle testcadeaus uit 0131 (zonder echte inhoud) verdwijnen: een Santa ziet enkel nog echte keuzes.
-- Staat zo'n testcadeau toch al in een grant of in een bewaard pakket, dan wordt het enkel uitgezet (zo gaat er nooit iets stuk).
update public.ss_gifts g set is_active = false
 where g.inventory_ref is null
   and (exists (select 1 from public.ss_gift_grants x where x.gift_id = g.id)
     or exists (select 1 from public.ss_package_parts pp where pp.kind = 'box' and pp.content::text like '%"' || g.id || '"%'));
delete from public.ss_gifts g
 where g.inventory_ref is null
   and not exists (select 1 from public.ss_gift_grants x where x.gift_id = g.id)
   and not exists (select 1 from public.ss_package_parts pp where pp.kind = 'box' and pp.content::text like '%"' || g.id || '"%');

-- =================================================================
-- Per rij maximaal één cadeau: 1 boeket, 1 soort bier, 1 lamp, ...
--   Uit elke rij mag je er één kiezen; het totaal is dus niet meer beperkt tot 3 (box_max wordt 6 = aantal rijen).
--   ss_gifts.grp is de "rij" (vaas, bier, decor, lamp, sneeuwbol, outfit). De server weigert twee cadeaus uit dezelfde rij,
--   en ss_gift_catalog() geeft de rij mee zodat de app ze netjes per rij kan tonen.
-- =================================================================
alter table public.ss_gifts add column if not exists grp text;

-- het aantal cadeaus wordt nu bepaald door de rijen (uit elke rij één, zes rijen): het totaal-maximum van 3 vervalt
alter table public.ss_events alter column config set default '{"min_options": 3, "min_text_options": 2, "box_min": 1, "box_max": 6}'::jsonb;
update public.ss_events set config = jsonb_set(config, '{box_max}', '6'::jsonb) where coalesce((config->>'box_max')::int, 3) < 6;

update public.ss_gifts set grp = case
  when id like 'ss26\_vaas%'   then 'vaas'
  when id like 'ss26\_bier%'   then 'bier'
  when id like 'ss26\_sdecor%' then 'decor'
  when id like 'ss26\_slamp%'  then 'lamp'
  when id like 'ss26\_ssnow%'  then 'sneeuwbol'
  when category = 'outfit' and for_body is not null then 'outfit'
  else grp end
where grp is null;

create or replace function public._ss_clean_box(p_event uuid, p_receiver uuid, p_content jsonb, p_cfg jsonb)
returns jsonb as $$
declare
  v_ids jsonb := coalesce(p_content->'gifts', '[]'::jsonb);
  v_max int := coalesce((p_cfg->>'box_max')::int, 6);
  v_out text[] := '{}'; v_grp text[] := '{}'; x text; g public.ss_gifts;
begin
  if jsonb_typeof(v_ids) <> 'array' then raise exception 'Ongeldige inhoud.'; end if;
  for x in select jsonb_array_elements_text(v_ids) loop
    if x = any (v_out) then continue; end if;
    select * into g from public.ss_gifts where id = x;
    if g.id is null or not public._ss_gift_ok(g, p_event, p_receiver) then raise exception 'Een van deze cadeaus is niet (meer) beschikbaar.'; end if;
    if g.grp is not null then
      if g.grp = any (v_grp) then raise exception 'Je kan maar één cadeau per rij kiezen (bijvoorbeeld één boeket of één bier).'; end if;
      v_grp := v_grp || g.grp;
    end if;
    v_out := v_out || x;
  end loop;
  if coalesce(array_length(v_out, 1), 0) > v_max then raise exception 'Je kan maximaal % cadeaus kiezen.', v_max; end if;
  return jsonb_build_object('gifts', to_jsonb(v_out));
end;
$$ language plpgsql stable security definer set search_path = public;
revoke all on function public._ss_clean_box(uuid, uuid, jsonb, jsonb) from public, anon, authenticated;

create or replace function public.ss_gift_catalog()
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
  a public.ss_assignments;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null or now() < e.starts_at then raise exception 'Het Secret Santa-event is nog niet gestart.'; end if;
  select * into a from public.ss_assignments where event_id = e.id and giver_id = v_uid;
  if a.giver_id is null or a.drawn_at is null then raise exception 'Trek eerst je Secret Santa-kaartje.'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'description', g.description, 'image', g.image_path,
                     'emoji', g.emoji, 'category', g.category, 'rarity', g.rarity, 'grp', g.grp) order by g.sort, g.name)
                     from public.ss_gifts g where public._ss_gift_ok(g, e.id, a.receiver_id)), '[]'::jsonb);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_gift_catalog() from public, anon;
grant execute on function public.ss_gift_catalog() to authenticated;
