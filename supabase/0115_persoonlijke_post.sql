-- =================================================================
-- 0115 — De brievenbus voor persoonlijke briefjes
--
-- Tot nu toe zat er enkel het briefje van de Sint in de brievenbus. Nu kan er ook een gewoon briefje in komen,
-- van iemand voor iemand, op het moment dat jij het wil: het blijft in de brievenbus tot het weggehaald wordt.
--
-- De teksten staan bewust NIET in dit bestand: de repository en de website zijn hiervoor geen plek.
-- Een briefje verstuur je met een eigen bestandje in supabase/prive/ (alleen op je eigen computer), bv. briefje_nick.sql.
-- De tabel is afgesloten: enkel get_my_mail() geeft jou de briefjes die voor jou zijn en al bezorgd mogen worden.
--
-- Vereist 0106. Additief + idempotent: mag opnieuw.
-- =================================================================

create table if not exists public.mail_notes (
  id uuid primary key default gen_random_uuid(),
  to_user uuid not null references public.profiles(id),
  sender text not null default '',
  body text not null,
  deliver_at timestamptz not null default now(),       -- pas vanaf dan zit het in de brievenbus
  created_at timestamptz not null default now()
);
alter table public.mail_notes enable row level security;
revoke all on table public.mail_notes from public, anon, authenticated;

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

  select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'sender', n.sender, 'body', n.body, 'at', n.deliver_at) order by n.deliver_at desc), '[]'::jsonb)
    into v_notes from public.mail_notes n where n.to_user = v_user and n.deliver_at <= now();
  return v_out || jsonb_build_object('notes', v_notes);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.get_my_mail() from public, anon;
grant execute on function public.get_my_mail() to authenticated;
