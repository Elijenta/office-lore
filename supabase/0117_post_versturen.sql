-- =================================================================
-- 0117 — Elkaar post sturen vanuit de app
--
-- Tot nu toe kwamen briefjes enkel via een privébestandje in de brievenbus. Nu kan iedereen vanuit de app een briefje
-- schrijven voor één persoon of voor iedereen (de anderen), en het komt in hun brievenbus terecht.
--
-- Hoe het veilig blijft:
--  * De tabel mail_notes blijft helemaal afgesloten. Er is geen manier om ze rechtstreeks te lezen of te schrijven.
--  * Een briefje versturen kan enkel via send_my_mail(): de afzender komt uit je eigen login (niet uit wat de app meestuurt),
--    de ontvangers moeten leden van de app zijn, en je kan niet naar jezelf sturen.
--  * Bij meerdere ontvangers krijgt iedereen een eigen kopie: gelezen/ongelezen is dus voor elk apart.
--  * Een briefje lezen kan enkel de ontvanger, via get_my_mail() (die enkel jouw eigen post teruggeeft).
--  * Beperking tegen spam: maximaal 60 briefjes per dag per afzender, en een briefje is maximaal 1500 tekens.
--
-- Vereist 0115 + 0116. Additief + idempotent: mag opnieuw.
-- =================================================================

alter table public.mail_notes add column if not exists from_user uuid references public.profiles(id) on delete set null;
alter table public.mail_notes add column if not exists to_all boolean not null default false;   -- voor meerdere mensen tegelijk

-- get_my_mail geeft nu ook mee van wie (om te kunnen antwoorden) en of het voor meerdere mensen was
create or replace function public.get_my_mail()
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_ref text;
  v_at timestamptz;
  v_body text;
  v_notes jsonb;
  v_out jsonb := jsonb_build_object('letter', null);
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;

  select ref, claimed_at into v_ref, v_at from public.xmas_sint_gifts where user_id = v_user;
  if v_ref is not null and now() < v_at + interval '7 days' then
    select body into v_body from public.xmas_sint_letters where ref = v_ref;
    v_out := jsonb_build_object('letter', v_body, 'until', v_at + interval '7 days');
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'sender', n.sender, 'body', n.body, 'at', n.deliver_at,
                                               'read', n.read_at is not null, 'from', n.from_user, 'all', n.to_all)
                           order by n.deliver_at desc), '[]'::jsonb)
    into v_notes from public.mail_notes n where n.to_user = v_user and n.deliver_at <= now();
  return v_out || jsonb_build_object('notes', v_notes);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.get_my_mail() from public, anon;
grant execute on function public.get_my_mail() to authenticated;

-- een briefje versturen naar één of meer leden
create or replace function public.send_my_mail(p_to uuid[], p_body text)
returns jsonb as $$
declare
  v_user uuid := auth.uid();
  v_body text := btrim(coalesce(p_body, ''));
  v_name text;
  v_to uuid[];
  v_n int;
begin
  if v_user is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  if char_length(v_body) < 1 then raise exception 'Leeg briefje'; end if;
  if char_length(v_body) > 1500 then raise exception 'Te lang (max 1500 tekens)'; end if;

  -- enkel echte, actieve leden van de app, niet jezelf, geen dubbels
  select coalesce(array_agg(distinct m.user_id), '{}') into v_to
    from public.app_memberships m
   where m.app_id = 'officelore' and m.is_active = true and m.user_id = any (coalesce(p_to, '{}')) and m.user_id <> v_user;
  v_n := coalesce(array_length(v_to, 1), 0);
  if v_n < 1 then raise exception 'Kies iemand om naar te sturen'; end if;
  if v_n > 12 then raise exception 'Te veel ontvangers'; end if;

  if (select count(*) from public.mail_notes where from_user = v_user and created_at > now() - interval '1 day') + v_n > 60 then
    raise exception 'Je hebt vandaag al veel post gestuurd. Probeer het morgen opnieuw.';
  end if;

  select coalesce(nullif(btrim(first_name), ''), nullif(btrim(display_name), ''), 'Iemand') into v_name from public.profiles where id = v_user;
  v_name := initcap(v_name);

  insert into public.mail_notes (to_user, sender, body, deliver_at, from_user, to_all)
  select t, v_name, v_body, now(), v_user, v_n > 1 from unnest(v_to) as t;

  return jsonb_build_object('ok', true, 'sent', v_n);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.send_my_mail(uuid[], text) from public, anon;
grant execute on function public.send_my_mail(uuid[], text) to authenticated;
