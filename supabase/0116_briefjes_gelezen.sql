-- =================================================================
-- 0116 — Gelezen briefjes onthouden in de database
--
-- In 0115 bleef "gelezen" enkel in de browser staan: op een ander toestel kwam een gelezen briefje opnieuw als nieuw binnen.
-- Nu onthoudt de database per briefje wanneer de ontvanger het opende. Zo zit het overal onder "Oude brieven".
-- (Het briefje van de Sint blijft zoals het was: dat ligt maar 7 dagen in de brievenbus.)
--
-- Vereist 0115. Additief + idempotent: mag opnieuw.
-- =================================================================

alter table public.mail_notes add column if not exists read_at timestamptz;

-- get_my_mail geeft nu per briefje ook mee of het al gelezen is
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

  select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'sender', n.sender, 'body', n.body, 'at', n.deliver_at, 'read', n.read_at is not null) order by n.deliver_at desc), '[]'::jsonb)
    into v_notes from public.mail_notes n where n.to_user = v_user and n.deliver_at <= now();
  return v_out || jsonb_build_object('notes', v_notes);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.get_my_mail() from public, anon;
grant execute on function public.get_my_mail() to authenticated;

-- "ik heb mijn post gelezen": enkel jouw eigen, al bezorgde briefjes, en enkel de nog ongelezen
create or replace function public.mark_my_mail_read()
returns void as $$
begin
  if auth.uid() is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  update public.mail_notes set read_at = now()
   where to_user = auth.uid() and deliver_at <= now() and read_at is null;
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.mark_my_mail_read() from public, anon;
grant execute on function public.mark_my_mail_read() to authenticated;
