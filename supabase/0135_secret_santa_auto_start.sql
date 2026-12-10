-- =================================================================
-- 0135 — 🎅 Secret Santa: het event start vanzelf op het begintijdstip
--
-- Tot nu toe moest je het event met `select public.ss_admin_start_event('christmas-2026');` starten. Dat hoeft niet meer:
-- zodra het begintijdstip (vr 11 dec 2026, 09:00 Belgische tijd) voorbij is, start de eerste speler die de app opent het event
-- (de kaartjes worden dan eerlijk willekeurig verdeeld over alle actieve leden). Handmatig starten kan nog altijd.
--
--   * _ss_auto_start()   start het draft-event waarvan het begintijdstip voorbij is en dat nog geen toewijzingen heeft.
--                        Gelijktijdige starts zijn veilig: ss_admin_start_event vergrendelt de rij en weigert een tweede keer.
--   * ss_get_state()     roept hem aan wanneer er nog geen actief event is.
--
-- Vereist 0130 t/m 0132. Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

do $$
begin
  if to_regprocedure('public.ss_admin_start_event(text)') is null or to_regclass('public.ss_gift_grants') is null then
    raise exception 'Draai eerst 0130, 0131 en 0132.';
  end if;
end $$;

create or replace function public._ss_auto_start()
returns void as $$
declare e public.ss_events;
begin
  select * into e from public.ss_events
   where status = 'draft' and starts_at <= now() and now() < deadline_at
     and not exists (select 1 from public.ss_assignments x where x.event_id = ss_events.id)
   order by starts_at desc limit 1;
  if e.id is null then return; end if;
  begin
    perform public.ss_admin_start_event(e.slug);
  exception when others then
    null;   -- iemand anders was net sneller, of er zijn (nog) te weinig deelnemers: de volgende keer opnieuw
  end;
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public._ss_auto_start() from public, anon, authenticated;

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
  if e.id is null then
    perform public._ss_auto_start();                 -- het event start vanzelf op het begintijdstip (zie hierboven)
    select * into e from public._ss_event();
  end if;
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
