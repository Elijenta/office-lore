-- =================================================================
-- 0131 — 🎅 Secret Santa — fase 3: cadeausysteem (Personal Gift Box), inpakken en verzegelen
--
-- Wat zit hierin:
--   * ss_gifts           de uitbreidbare catalogus van digitale cadeaus (id, naam, beschrijving, afbeelding, categorie, rarity,
--                        beschikbaarheid, en de verwijzing naar het echte inventory-item). Nu met PLACEHOLDERS (inventory_ref leeg):
--                        zet die op is_active = false zodra je echte items toevoegt.
--   * ss_gift_catalog()  wat JIJ voor jouw ontvanger mag kiezen (items die hij al bezit zie je niet)
--   * ss_save_part('box', {"gifts": [...]})   de Personal Gift Box bewaren (1 tot 3 items, instelbaar in ss_events.config)
--   * ss_save_wrap(...)  inpakpapier, lint, strik, naamkaartje en boodschap bewaren
--   * ss_seal_package(...) / ss_reopen_package()   verzegelen ("Seal & Deliver") en tot de deadline heropenen
--
-- Het echt toekennen van de items aan de ontvanger gebeurt pas bij het openen van het pakket (fase 4).
--
-- Een nieuw cadeau toevoegen = een afbeelding + één rij, bijvoorbeeld:
--   insert into public.ss_gifts (id, name, description, image_path, category, rarity, inventory_kind, inventory_ref)
--   values ('ss26_snowglobe', 'Snow Globe', 'Sneeuwt zachtjes op je bureau.', 'art/secret-santa/snowglobe.webp', 'desk_decor', 'rare', 'furniture', 'kerst-sneeuwbol');
--
-- Vereist 0130. Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

create table if not exists public.ss_gifts (
  id text primary key,
  event_id uuid references public.ss_events(id) on delete cascade,   -- null = voor alle jaren
  name text not null,
  description text not null default '',
  image_path text,                      -- leeg = de app toont de emoji als placeholder
  emoji text,
  category text not null check (category in ('outfit', 'pet', 'pet_outfit', 'desk_decor', 'room_decor', 'collectible', 'accessory', 'furniture')),
  rarity text not null default 'common' check (rarity in ('common', 'rare', 'epic', 'legendary')),
  available_from timestamptz,
  available_until timestamptz,
  is_active boolean not null default true,
  inventory_kind text check (inventory_kind in ('outfit_set', 'pet', 'pet_outfit', 'furniture', 'house_item', 'frame', 'poem_bg')),
  inventory_ref text,                   -- het id in de echte catalogustabel (leeg = placeholder)
  sort int not null default 0,
  created_at timestamptz not null default now()
);
alter table public.ss_gifts enable row level security;
revoke all on public.ss_gifts from authenticated, anon;    -- geen rechtstreekse toegang: de catalogus loopt via ss_gift_catalog()

insert into public.ss_gifts (id, name, description, emoji, category, rarity, sort) values
  ('ss26_outfit_elf',       'Elf Outfit',       'Een speelse kerstelf met belletjes.',      '🧝', 'outfit',      'rare',      1),
  ('ss26_outfit_nutcracker','Nutcracker Guard', 'Rood-gouden notenkraker.',                 '💂', 'outfit',      'epic',      2),
  ('ss26_pet_reindeer',     'Baby Reindeer',    'Een rendiertje met zachte gloed.',         '🦌', 'pet',         'epic',      3),
  ('ss26_petfit_scarf',     'Cozy Pet Scarf',   'Een warme sjaal voor je pet.',             '🧣', 'pet_outfit',  'common',    4),
  ('ss26_desk_globe',       'Snow Globe',       'Sneeuwt zachtjes op je bureau.',           '🔮', 'desk_decor',  'rare',      5),
  ('ss26_desk_candle',      'Advent Candle',    'Warm kaarslicht.',                         '🕯️', 'desk_decor',  'common',    6),
  ('ss26_room_lights',      'Fairy Lights',     'Lichtsnoer voor je hoekje.',               '✨', 'room_decor',  'common',    7),
  ('ss26_room_wreath',      'Pine Wreath',      'Een krans met rode strik.',                '🎄', 'room_decor',  'rare',      8),
  ('ss26_collect_bauble',   'Golden Bauble',    'Gegraveerd met het jaar.',                 '🔔', 'collectible', 'legendary', 9),
  ('ss26_acc_hat',          'Santa Hat Pin',    'Een speldje voor je karakter.',            '🎅', 'accessory',   'rare',      10),
  ('ss26_furn_armchair',    'Hearth Armchair',  'Fauteuil bij de open haard.',              '🛋️', 'furniture',   'epic',      11),
  ('ss26_furn_stocking',    'Stocking Rail',    'Een rail met kousen voor de haard.',       '🧦', 'furniture',   'rare',      12)
on conflict (id) do nothing;

-- ---------- bezit de ontvanger dit al? ----------
create or replace function public._ss_owns(p_user uuid, p_kind text, p_ref text)
returns boolean as $$
declare v_tbl text; v_col text; v_hit boolean;
begin
  if p_ref is null or p_kind is null then return false; end if;       -- placeholder: nog niets te bezitten
  select t, c into v_tbl, v_col from (values
    ('outfit_set', 'user_character_outfits', 'set_id'), ('pet', 'user_pets', 'species_id'), ('pet_outfit', 'user_pet_outfits', 'outfit_id'),
    ('furniture', 'user_room_furniture', 'item_id'), ('house_item', 'user_house_items', 'item_id'),
    ('frame', 'user_nickname_frames', 'frame_id'), ('poem_bg', 'user_poem_backgrounds', 'background_id')) m(k, t, c) where m.k = p_kind;
  if v_tbl is null or to_regclass('public.' || v_tbl) is null then return false; end if;
  execute format('select exists (select 1 from public.%I where user_id = $1 and %I = $2)', v_tbl, v_col) into v_hit using p_user, p_ref;
  return coalesce(v_hit, false);
end;
$$ language plpgsql stable security definer set search_path = public;
revoke all on function public._ss_owns(uuid, text, text) from public, anon, authenticated;

-- is dit cadeau nu te kiezen voor deze ontvanger?
create or replace function public._ss_gift_ok(g public.ss_gifts, p_event uuid, p_receiver uuid)
returns boolean as $$
  select g.is_active and (g.event_id is null or g.event_id = p_event)
     and (g.available_from is null or g.available_from <= now()) and (g.available_until is null or g.available_until > now())
     and not public._ss_owns(p_receiver, g.inventory_kind, g.inventory_ref);
$$ language sql stable security definer set search_path = public;
revoke all on function public._ss_gift_ok(public.ss_gifts, uuid, uuid) from public, anon, authenticated;

-- ---------- wat jij voor je ontvanger mag kiezen ----------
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
                     'emoji', g.emoji, 'category', g.category, 'rarity', g.rarity) order by g.sort, g.name)
                     from public.ss_gifts g where public._ss_gift_ok(g, e.id, a.receiver_id)), '[]'::jsonb);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_gift_catalog() from public, anon;
grant execute on function public.ss_gift_catalog() to authenticated;

-- de Gift Box schoonmaken: lijst van unieke, beschikbare cadeau-id's binnen de grenzen
create or replace function public._ss_clean_box(p_event uuid, p_receiver uuid, p_content jsonb, p_cfg jsonb)
returns jsonb as $$
declare
  v_ids jsonb := coalesce(p_content->'gifts', '[]'::jsonb);
  v_max int := coalesce((p_cfg->>'box_max')::int, 3);
  v_out text[] := '{}'; x text; g public.ss_gifts;
begin
  if jsonb_typeof(v_ids) <> 'array' then raise exception 'Ongeldige inhoud.'; end if;
  for x in select jsonb_array_elements_text(v_ids) loop
    if x = any (v_out) then continue; end if;
    select * into g from public.ss_gifts where id = x;
    if g.id is null or not public._ss_gift_ok(g, p_event, p_receiver) then raise exception 'Een van deze cadeaus is niet (meer) beschikbaar.'; end if;
    v_out := v_out || x;
  end loop;
  if coalesce(array_length(v_out, 1), 0) > v_max then raise exception 'Je kan maximaal % cadeaus kiezen.', v_max; end if;
  return jsonb_build_object('gifts', to_jsonb(v_out));
end;
$$ language plpgsql stable security definer set search_path = public;
revoke all on function public._ss_clean_box(uuid, uuid, jsonb, jsonb) from public, anon, authenticated;

-- ---------- een draft bewaren (nu ook de Gift Box) ----------
create or replace function public.ss_save_part(p_kind text, p_content jsonb)
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
  a public.ss_assignments;
  p public.ss_packages;
  v_clean jsonb;
  v_complete boolean;
  v_n int;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null or now() < e.starts_at then raise exception 'Het Secret Santa-event is nog niet gestart.'; end if;
  if now() > e.deadline_at then raise exception 'De deadline is voorbij: je pakket is vergrendeld.'; end if;
  if p_kind not in ('letter', 'title', 'poem', 'coupon', 'box') then raise exception 'Onbekend onderdeel.'; end if;
  select * into a from public.ss_assignments where event_id = e.id and giver_id = v_uid;
  if a.giver_id is null then raise exception 'Je doet dit jaar niet mee aan Secret Santa.'; end if;
  if a.drawn_at is null then raise exception 'Trek eerst je Secret Santa-kaartje.'; end if;
  select * into p from public.ss_packages where event_id = e.id and giver_id = v_uid for update;
  if p.id is null then raise exception 'Je pakket bestaat niet.'; end if;
  if p.status <> 'draft' then raise exception 'Je pakket is al verzegeld. Heropen het eerst om iets te wijzigen.'; end if;
  if p_kind = 'box' then
    v_clean := public._ss_clean_box(e.id, a.receiver_id, p_content, e.config);
    v_n := jsonb_array_length(v_clean->'gifts');
    v_complete := v_n >= coalesce((e.config->>'box_min')::int, 1) and v_n <= coalesce((e.config->>'box_max')::int, 3);
  else
    v_clean := public._ss_clean_part(p_kind, p_content, e.id);
    v_complete := public._ss_part_complete(p_kind, v_clean);
  end if;
  insert into public.ss_package_parts (package_id, kind, content, is_complete, updated_at)
  values (p.id, p_kind, v_clean, v_complete, now())
  on conflict (package_id, kind) do update set content = excluded.content, is_complete = excluded.is_complete, updated_at = now();
  update public.ss_packages set updated_at = now() where id = p.id;
  return jsonb_build_object('kind', p_kind, 'complete', v_complete, 'content', v_clean, 'summary', public._ss_pkg_summary(p.id, e.config));
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_save_part(text, jsonb) from public, anon;
grant execute on function public.ss_save_part(text, jsonb) to authenticated;

-- ---------- het inpakken ----------
create or replace function public._ss_clean_wrap(p_event uuid, p_wrap jsonb)
returns jsonb as $$
declare w jsonb := coalesce(p_wrap, '{}'::jsonb);
begin
  if jsonb_typeof(w) <> 'object' then raise exception 'Ongeldige inhoud.'; end if;
  return jsonb_build_object('paper', public._ss_style('wrap_paper', w->>'paper', p_event),
                            'ribbon', public._ss_style('ribbon', w->>'ribbon', p_event),
                            'bow', public._ss_style('bow', w->>'bow', p_event),
                            'tag', btrim(public._ss_txt(w->>'tag', 24, 'Het naamkaartje')),
                            'message', btrim(public._ss_txt(w->>'message', 60, 'De boodschap')));
end;
$$ language plpgsql stable security definer set search_path = public;
revoke all on function public._ss_clean_wrap(uuid, jsonb) from public, anon, authenticated;

create or replace function public.ss_save_wrap(p_wrap jsonb)
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
  p public.ss_packages;
  v_wrap jsonb;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null or now() < e.starts_at then raise exception 'Het Secret Santa-event is nog niet gestart.'; end if;
  if now() > e.deadline_at then raise exception 'De deadline is voorbij: je pakket is vergrendeld.'; end if;
  select pk.* into p from public.ss_packages pk join public.ss_assignments a on a.event_id = pk.event_id and a.giver_id = pk.giver_id
   where pk.event_id = e.id and pk.giver_id = v_uid and a.drawn_at is not null for update of pk;
  if p.id is null then raise exception 'Trek eerst je Secret Santa-kaartje.'; end if;
  if p.status <> 'draft' then raise exception 'Je pakket is al verzegeld. Heropen het eerst om iets te wijzigen.'; end if;
  v_wrap := public._ss_clean_wrap(e.id, p_wrap);
  update public.ss_packages set wrap = v_wrap, updated_at = now() where id = p.id;
  return v_wrap;
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_save_wrap(jsonb) from public, anon;
grant execute on function public.ss_save_wrap(jsonb) to authenticated;

-- ---------- Seal & Deliver ----------
create or replace function public.ss_seal_package(p_wrap jsonb default null)
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
  p public.ss_packages;
  v_sum jsonb;
  v_box jsonb;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null or now() < e.starts_at then raise exception 'Het Secret Santa-event is nog niet gestart.'; end if;
  if now() > e.deadline_at then raise exception 'De deadline is voorbij: je pakket is vergrendeld.'; end if;
  select pk.* into p from public.ss_packages pk join public.ss_assignments a on a.event_id = pk.event_id and a.giver_id = pk.giver_id
   where pk.event_id = e.id and pk.giver_id = v_uid and a.drawn_at is not null for update of pk;
  if p.id is null then raise exception 'Trek eerst je Secret Santa-kaartje.'; end if;
  if p.status <> 'draft' then raise exception 'Je pakket is al verzegeld.'; end if;
  v_sum := public._ss_pkg_summary(p.id, e.config);
  if not (v_sum->>'can_seal')::boolean then
    raise exception 'Je pakket is nog niet klaar: je hebt de Personal Gift Box nodig en minstens % van de vier andere cadeaus.', coalesce((e.config->>'min_text_options')::int, 2);
  end if;
  -- de gekozen cadeaus moeten nog steeds kunnen (beschikbaarheid, of de ontvanger ze intussen al kreeg)
  select content into v_box from public.ss_package_parts where package_id = p.id and kind = 'box';
  begin
    perform public._ss_clean_box(e.id, p.receiver_id, v_box, e.config);
  exception when others then
    raise exception 'Een van je cadeaus in de Personal Gift Box is niet meer beschikbaar. Kies opnieuw.';
  end;
  if p_wrap is not null or p.wrap = '{}'::jsonb then
    update public.ss_packages set wrap = public._ss_clean_wrap(e.id, coalesce(p_wrap, p.wrap)) where id = p.id;
  end if;
  update public.ss_packages set status = 'sealed', sealed_at = now(), updated_at = now() where id = p.id returning * into p;
  return jsonb_build_object('status', p.status, 'sealed_at', p.sealed_at, 'wrap', p.wrap);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_seal_package(jsonb) from public, anon;
grant execute on function public.ss_seal_package(jsonb) to authenticated;

-- heropenen kan tot de deadline (daarna blijft het zoals het is)
create or replace function public.ss_reopen_package()
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
  p public.ss_packages;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null or now() < e.starts_at then raise exception 'Het Secret Santa-event is nog niet gestart.'; end if;
  if now() > e.deadline_at then raise exception 'De deadline is voorbij: je pakket is vergrendeld.'; end if;
  select * into p from public.ss_packages where event_id = e.id and giver_id = v_uid for update;
  if p.id is null then raise exception 'Je pakket bestaat niet.'; end if;
  if p.status <> 'sealed' then raise exception 'Je pakket is niet verzegeld.'; end if;
  update public.ss_packages set status = 'draft', sealed_at = null, updated_at = now() where id = p.id;
  return jsonb_build_object('status', 'draft');
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_reopen_package() from public, anon;
grant execute on function public.ss_reopen_package() to authenticated;

comment on table public.ss_gifts is '0131 secret santa cadeaus';
