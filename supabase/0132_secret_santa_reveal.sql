-- =================================================================
-- 0132 — 🎅 Secret Santa — fase 4: kerstboom, onthulling, bedankjes en Christmas Memories
--
--   * ss_tree_state()     de gezamenlijke kerstboom: voor wie een pakket klaarstaat + inpakstijl. Nooit wie het maakte, nooit de inhoud.
--   * ss_open_package()   pas vanaf het onthullingsuur: geeft jouw pakket vrij en KENT DE CADEAUS TOE aan jouw inventory
--                         (eenmalig: de tabel ss_gift_grants houdt per pakket en cadeau één rij bij, dus nooit dubbel).
--                         Een titel wordt een gewone titel in jouw collectie en kan je dragen met set_room_title.
--   * ss_redeem_coupon()  de tegoedbon één keer inwisselen; de schenker krijgt een briefje in de brievenbus
--   * ss_send_thanks(..)  een bedankbericht naar je Secret Santa, in de brievenbus
--   * ss_my_memories()    alles wat je ooit kreeg, per jaar (privé)
--   * deadline-fallback   na de deadline wordt elk pakket dat nog niet verzegeld is, vanzelf afgewerkt (zie _ss_finalize):
--                         een pakket dat aan de regels voldoet wordt verzegeld; anders krijgt de ontvanger wat de Santa zelf
--                         geldig invulde plus één cadeau van de kerstelven. Er wordt NOOIT tekst namens iemand gemaakt.
--
-- Vereist 0130 en 0131 (en 0075/0100 voor titels, 0115/0117 voor de brievenbus). Additief + idempotent.
-- =================================================================

alter table public.ss_events   add column if not exists finalized_at timestamptz;
alter table public.ss_packages add column if not exists filled_by_elves boolean not null default false;

create table if not exists public.ss_gift_grants (
  package_id uuid not null references public.ss_packages(id) on delete cascade,
  gift_id text not null,
  user_id uuid not null references public.profiles(id),
  placeholder boolean not null default false,
  granted_at timestamptz not null default now(),
  primary key (package_id, gift_id)
);
create table if not exists public.ss_coupon_redemptions (
  package_id uuid primary key references public.ss_packages(id) on delete cascade,
  redeemed_at timestamptz not null default now()
);
create table if not exists public.ss_thanks (
  package_id uuid primary key references public.ss_packages(id) on delete cascade,
  sent_at timestamptz not null default now()
);
alter table public.ss_gift_grants enable row level security;
alter table public.ss_coupon_redemptions enable row level security;
alter table public.ss_thanks enable row level security;
revoke all on public.ss_gift_grants, public.ss_coupon_redemptions, public.ss_thanks from authenticated, anon;

-- een persoonlijke Secret Santa-titel mag in character_titles (hint: dezelfde soort als de kerst-titels)
alter table public.character_titles drop constraint if exists character_titles_unlock_kind_check;
alter table public.character_titles add constraint character_titles_unlock_kind_check check (unlock_kind in ('claims', 'sweeps', 'boxes', 'drop', 'xmas'));

-- ---------- een cadeau echt in de inventory zetten (idempotent) ----------
create or replace function public._ss_grant_gift(p_user uuid, p_kind text, p_ref text)
returns void as $$
begin
  if p_ref is null or p_kind is null then return; end if;
  if p_kind = 'outfit_set' and to_regclass('public.user_character_outfits') is not null then
    insert into public.user_character_outfits (user_id, set_id, source) values (p_user, p_ref, 'secret_santa') on conflict do nothing;
  elsif p_kind = 'pet' and to_regclass('public.user_pets') is not null then
    insert into public.user_pets (user_id, species_id, source) values (p_user, p_ref, 'secret_santa') on conflict do nothing;
  elsif p_kind = 'pet_outfit' and to_regclass('public.user_pet_outfits') is not null then
    insert into public.user_pet_outfits (user_id, outfit_id, source) values (p_user, p_ref, 'secret_santa') on conflict do nothing;
  elsif p_kind = 'furniture' and to_regclass('public.user_room_furniture') is not null then
    insert into public.user_room_furniture (user_id, item_id, source) values (p_user, p_ref, 'secret_santa') on conflict do nothing;
  elsif p_kind = 'house_item' and to_regclass('public.user_house_items') is not null then
    insert into public.user_house_items (user_id, item_id, seen) values (p_user, p_ref, true) on conflict do nothing;   -- seen: het uitpakken meldt het al
  elsif p_kind = 'frame' and to_regclass('public.user_nickname_frames') is not null then
    insert into public.user_nickname_frames (user_id, frame_id, source) values (p_user, p_ref, 'secret_santa') on conflict do nothing;
  elsif p_kind = 'poem_bg' and to_regclass('public.user_poem_backgrounds') is not null then
    insert into public.user_poem_backgrounds (user_id, background_id, source) values (p_user, p_ref, 'secret_santa') on conflict do nothing;
  end if;
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public._ss_grant_gift(uuid, text, text) from public, anon, authenticated;

-- naam voor een briefje (zoals send_my_mail)
create or replace function public._ss_name(p_user uuid)
returns text as $$
  select initcap(coalesce(nullif(btrim(first_name), ''), nullif(btrim(display_name), ''), 'Iemand')) from public.profiles where id = p_user;
$$ language sql stable security definer set search_path = public;
revoke all on function public._ss_name(uuid) from public, anon, authenticated;

-- ---------- na de deadline: elk niet-verzegeld pakket afwerken ----------
create or replace function public._ss_finalize(e public.ss_events)
returns void as $$
declare
  p public.ss_packages;
  v_sum jsonb;
  v_gift text;
  v_wrap jsonb;
begin
  if e.id is null or now() <= e.deadline_at then return; end if;
  update public.ss_events set finalized_at = now() where id = e.id and finalized_at is null;
  if not found then return; end if;                                  -- iemand anders was ons voor
  v_wrap := public._ss_clean_wrap(e.id, '{}'::jsonb);
  for p in select * from public.ss_packages where event_id = e.id and status = 'draft' order by id for update loop
    v_sum := public._ss_pkg_summary(p.id, e.config);
    if (v_sum->>'can_seal')::boolean then
      update public.ss_packages set status = 'sealed', sealed_at = now(), updated_at = now(),
             wrap = case when wrap = '{}'::jsonb then v_wrap else wrap end where id = p.id;
    else
      if not (v_sum->>'box_done')::boolean then
        select g.id into v_gift from public.ss_gifts g where public._ss_gift_ok(g, e.id, p.receiver_id) order by md5(p.id::text || g.id) limit 1;
        if v_gift is not null then
          insert into public.ss_package_parts (package_id, kind, content, is_complete, updated_at)
          values (p.id, 'box', jsonb_build_object('gifts', jsonb_build_array(v_gift), 'elves', true), true, now())
          on conflict (package_id, kind) do update set content = excluded.content, is_complete = true, updated_at = now();
        end if;
      end if;
      update public.ss_packages set status = 'elves', filled_by_elves = true, sealed_at = now(), updated_at = now(),
             wrap = case when wrap = '{}'::jsonb then v_wrap else wrap end where id = p.id;
    end if;
  end loop;
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public._ss_finalize(public.ss_events) from public, anon, authenticated;

-- ---------- het pakket zoals de ontvanger het ziet (enkel voltooide onderdelen) ----------
create or replace function public._ss_package_json(p public.ss_packages, e public.ss_events)
returns jsonb as $$
declare
  v_part public.ss_package_parts;
  v_out jsonb := jsonb_build_object('event', jsonb_build_object('id', e.id, 'name', e.name, 'year', e.year),
                                    'opened_at', p.opened_at, 'giver_id', p.giver_id, 'wrap', p.wrap, 'elves', p.filled_by_elves);
  v_gifts jsonb;
  v_tid text := 'ss_' || e.year || '_' || substr(replace(p.id::text, '-', ''), 1, 10);
begin
  for v_part in select * from public.ss_package_parts where package_id = p.id and is_complete and kind in ('letter', 'poem') loop
    v_out := v_out || jsonb_build_object(v_part.kind, v_part.content);
  end loop;
  select * into v_part from public.ss_package_parts where package_id = p.id and kind = 'title' and is_complete;
  if v_part.package_id is not null then v_out := v_out || jsonb_build_object('title', v_part.content || jsonb_build_object('id', v_tid)); end if;
  select * into v_part from public.ss_package_parts where package_id = p.id and kind = 'coupon' and is_complete;
  if v_part.package_id is not null then
    v_out := v_out || jsonb_build_object('coupon', v_part.content || jsonb_build_object(
      'redeemed_at', (select r.redeemed_at from public.ss_coupon_redemptions r where r.package_id = p.id)));
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'description', g.description, 'image', g.image_path, 'emoji', g.emoji,
           'category', g.category, 'rarity', g.rarity, 'placeholder', g.inventory_ref is null) order by g.sort), '[]'::jsonb)
    into v_gifts
    from public.ss_package_parts bx, jsonb_array_elements_text(bx.content->'gifts') x(id)
    join public.ss_gifts g on g.id = x.id where bx.package_id = p.id and bx.kind = 'box' and bx.is_complete;
  v_out := v_out || jsonb_build_object('gifts', v_gifts,
    'thanks_sent', exists (select 1 from public.ss_thanks t where t.package_id = p.id));
  return v_out;
end;
$$ language plpgsql stable security definer set search_path = public;
revoke all on function public._ss_package_json(public.ss_packages, public.ss_events) from public, anon, authenticated;

-- ---------- de gezamenlijke kerstboom ----------
create or replace function public.ss_tree_state()
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null or now() < e.starts_at then return jsonb_build_object('slots', '[]'::jsonb); end if;
  if not exists (select 1 from public.ss_participants where event_id = e.id and user_id = v_uid) then raise exception 'Je doet dit jaar niet mee aan Secret Santa.'; end if;
  perform public._ss_finalize(e);
  return jsonb_build_object('slots', coalesce((
    select jsonb_agg(jsonb_build_object('receiver_id', r.user_id,
             'ready', (k.id is not null and k.status in ('sealed', 'opened', 'elves')),
             'wrap', case when k.id is not null and k.status in ('sealed', 'opened', 'elves')
                          then jsonb_build_object('paper', k.wrap->>'paper', 'ribbon', k.wrap->>'ribbon', 'bow', k.wrap->>'bow') end)
             order by md5(r.user_id::text || e.id::text))
      from public.ss_participants r left join public.ss_packages k on k.event_id = e.id and k.receiver_id = r.user_id
     where r.event_id = e.id), '[]'::jsonb));
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_tree_state() from public, anon;
grant execute on function public.ss_tree_state() to authenticated;

-- ---------- het pakket openen (enkel vanaf het onthullingsuur) ----------
create or replace function public.ss_open_package()
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
  p public.ss_packages;
  g public.ss_gifts;
  v_gift text;
  v_title jsonb;
  v_ins int;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null or now() < e.starts_at then raise exception 'Het Secret Santa-event is nog niet gestart.'; end if;
  if now() < e.reveal_at then raise exception 'Nog even geduld: je pakket kan pas op het onthullingsuur geopend worden.'; end if;
  perform public._ss_finalize(e);
  select * into p from public.ss_packages where event_id = e.id and receiver_id = v_uid for update;
  if p.id is null then raise exception 'Er staat geen pakket voor jou klaar.'; end if;
  if p.status = 'draft' then raise exception 'Je pakket is nog niet klaar.'; end if;
  if p.status <> 'opened' then
    -- de cadeaus: één keer per pakket en cadeau (ss_gift_grants), daarna pas naar de echte inventory
    for v_gift in select x.id from public.ss_package_parts bx, jsonb_array_elements_text(bx.content->'gifts') x(id)
                   where bx.package_id = p.id and bx.kind = 'box' and bx.is_complete loop
      select * into g from public.ss_gifts where id = v_gift;
      if g.id is null then continue; end if;
      insert into public.ss_gift_grants (package_id, gift_id, user_id, placeholder) values (p.id, g.id, v_uid, g.inventory_ref is null)
        on conflict do nothing;
      get diagnostics v_ins = row_count;
      if v_ins > 0 then perform public._ss_grant_gift(v_uid, g.inventory_kind, g.inventory_ref); end if;
    end loop;
    -- de titel: een gewone titel in je collectie
    v_title := public._ss_package_json(p, e)->'title';
    if v_title is not null then
      insert into public.character_titles (id, text, rarity, family, unlock_kind, hint, sort_order)
      values (v_title->>'id', v_title->>'text', 'epic', 'Secret Santa ' || e.year, 'xmas', 'Een titel van je Secret Santa', 900)
      on conflict (id) do nothing;
      insert into public.user_character_titles (user_id, title_id, source) values (v_uid, v_title->>'id', 'secret_santa') on conflict do nothing;
    end if;
    update public.ss_packages set status = 'opened', opened_at = now(), updated_at = now() where id = p.id returning * into p;
  end if;
  return public._ss_package_json(p, e);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_open_package() from public, anon;
grant execute on function public.ss_open_package() to authenticated;

-- ---------- de tegoedbon inwisselen ----------
create or replace function public.ss_redeem_coupon()
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  p public.ss_packages;
  v_title text;
  v_ins int;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select pk.* into p from public.ss_packages pk join public.ss_events ev on ev.id = pk.event_id
   where pk.receiver_id = v_uid and pk.status = 'opened' order by ev.year desc limit 1 for update of pk;
  if p.id is null then raise exception 'Open eerst je pakket.'; end if;
  select content->>'title' into v_title from public.ss_package_parts where package_id = p.id and kind = 'coupon' and is_complete;
  if v_title is null then raise exception 'Er zat geen tegoedbon in je pakket.'; end if;
  insert into public.ss_coupon_redemptions (package_id) values (p.id) on conflict do nothing;
  get diagnostics v_ins = row_count;
  if v_ins = 0 then raise exception 'Je hebt deze tegoedbon al ingewisseld.'; end if;
  insert into public.mail_notes (to_user, sender, body, deliver_at, from_user)
  values (p.giver_id, public._ss_name(v_uid), '🎟️ ' || public._ss_name(v_uid) || ' heeft je kerstbon “' || v_title || '” ingewisseld! Tijd om je belofte na te komen.', now(), v_uid);
  return jsonb_build_object('redeemed', true);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_redeem_coupon() from public, anon;
grant execute on function public.ss_redeem_coupon() to authenticated;

-- ---------- een bedankbericht (één per pakket) ----------
create or replace function public.ss_send_thanks(p_body text)
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  v_body text := btrim(coalesce(p_body, ''));
  p public.ss_packages;
  v_ins int;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  if char_length(v_body) < 3 then raise exception 'Schrijf een bedankbericht (minstens 3 tekens).'; end if;
  if char_length(v_body) > 1000 then raise exception 'Te lang (maximaal 1000 tekens).'; end if;
  select pk.* into p from public.ss_packages pk join public.ss_events ev on ev.id = pk.event_id
   where pk.receiver_id = v_uid and pk.status = 'opened' order by ev.year desc limit 1 for update of pk;
  if p.id is null then raise exception 'Open eerst je pakket.'; end if;
  insert into public.ss_thanks (package_id) values (p.id) on conflict do nothing;
  get diagnostics v_ins = row_count;
  if v_ins = 0 then raise exception 'Je hebt je Secret Santa al bedankt.'; end if;
  insert into public.mail_notes (to_user, sender, body, deliver_at, from_user)
  values (p.giver_id, public._ss_name(v_uid), '💌 ' || v_body, now(), v_uid);
  return jsonb_build_object('sent', true);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_send_thanks(text) from public, anon;
grant execute on function public.ss_send_thanks(text) to authenticated;

-- ---------- Christmas Memories: alles wat je ooit kreeg, per jaar ----------
create or replace function public.ss_my_memories()
returns jsonb as $$
declare v_uid uuid := auth.uid();
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  return coalesce((select jsonb_agg(public._ss_package_json(pk, ev) order by ev.year desc)
                     from public.ss_packages pk join public.ss_events ev on ev.id = pk.event_id
                    where pk.receiver_id = v_uid and pk.status = 'opened'), '[]'::jsonb);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_my_memories() from public, anon;
grant execute on function public.ss_my_memories() to authenticated;

-- ---------- de toestand: nu ook "staat er een pakket voor mij klaar?" en de deadline-afwerking ----------
create or replace function public.ss_get_state()
returns jsonb as $$
declare
  v_uid uuid := auth.uid();
  e public.ss_events;
  a public.ss_assignments;
  p public.ss_packages;
  k public.ss_packages;
  v_part boolean;
  v_started boolean;
  v_out jsonb;
  v_parts jsonb;
begin
  if v_uid is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into e from public._ss_event();
  if e.id is null then return jsonb_build_object('now', now(), 'event', null); end if;
  v_started := now() >= e.starts_at;
  if v_started then perform public._ss_finalize(e); end if;
  v_out := jsonb_build_object('now', now(), 'event', jsonb_build_object(
    'id', e.id, 'slug', e.slug, 'name', e.name, 'year', e.year, 'starts_at', e.starts_at, 'deadline_at', e.deadline_at,
    'reveal_at', e.reveal_at, 'config', e.config, 'started', v_started, 'locked', now() > e.deadline_at, 'revealed', now() >= e.reveal_at));
  select exists (select 1 from public.ss_participants where event_id = e.id and user_id = v_uid) into v_part;
  v_out := v_out || jsonb_build_object('participant', v_part);
  if not v_part or not v_started then return v_out; end if;

  select * into a from public.ss_assignments where event_id = e.id and giver_id = v_uid;
  v_out := v_out || jsonb_build_object('assignment', jsonb_build_object(
    'drawn', a.drawn_at is not null, 'card_slot', case when a.drawn_at is not null then a.card_slot end,
    'receiver_id', case when a.drawn_at is not null then a.receiver_id end));
  if a.drawn_at is not null then
    select * into p from public.ss_packages where event_id = e.id and giver_id = v_uid;
    if p.id is not null then
      select coalesce(jsonb_object_agg(kind, jsonb_build_object('content', content, 'complete', is_complete)), '{}'::jsonb)
        into v_parts from public.ss_package_parts where package_id = p.id;
      v_out := v_out || jsonb_build_object('package', jsonb_build_object(
        'status', p.status, 'wrap', p.wrap, 'sealed_at', p.sealed_at, 'elves', p.filled_by_elves, 'parts', v_parts, 'summary', public._ss_pkg_summary(p.id, e.config)));
    end if;
  end if;
  -- het pakket dat voor jou bedoeld is: pas na de onthulling en zonder iets van de inhoud
  if now() >= e.reveal_at then
    select * into k from public.ss_packages where event_id = e.id and receiver_id = v_uid;
    v_out := v_out || jsonb_build_object('incoming', jsonb_build_object('state',
      case when k.id is null then 'none' when k.status = 'opened' then 'opened' when k.status in ('sealed', 'elves') then 'ready' else 'waiting' end));
  end if;
  v_out := v_out || jsonb_build_object('progress', jsonb_build_object(
    'participants', (select count(*) from public.ss_participants where event_id = e.id),
    'cards_drawn', (select count(*) from public.ss_assignments where event_id = e.id and drawn_at is not null),
    'ready', (select count(*) from public.ss_packages q where q.event_id = e.id and (q.status in ('sealed', 'opened', 'elves')
              or (public._ss_pkg_summary(q.id, e.config)->>'can_seal')::boolean)),
    'delivered', (select count(*) from public.ss_packages where event_id = e.id and status in ('sealed', 'opened', 'elves')),
    'opened', (select count(*) from public.ss_packages where event_id = e.id and status = 'opened')));
  v_out := v_out || jsonb_build_object('styles', coalesce((
    select jsonb_agg(jsonb_build_object('kind', s.kind, 'id', s.id, 'label', s.label) order by s.kind, s.sort)
      from public.ss_styles s where s.is_active and (s.event_id is null or s.event_id = e.id)), '[]'::jsonb));
  return v_out;
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.ss_get_state() from public, anon;
grant execute on function public.ss_get_state() to authenticated;

comment on table public.ss_gift_grants is '0132 secret santa onthulling';
