-- =================================================================
-- 0102 — Kleinere bierfoto's (sneller laden)
--
-- Sommige bierfoto's zijn enorm (tot 10 MB). De app verkleint ze zelf in de
-- achtergrond en geeft de kleine versie aan deze functie. Het origineel wordt
-- eerst bewaard in beer_photo_backup. Alleen een foto die nu groter is dan
-- 150.000 tekens kan vervangen worden, en alleen door een kleinere.
--
-- Een origineel terugzetten (in de SQL editor), bijvoorbeeld voor 1 bier:
--   update public.beers b set image_url = k.image_url
--   from public.beer_photo_backup k where k.beer_id = b.id and b.name = 'Gouden Carolus Tripel';
-- Alle originelen terugzetten: dezelfde opdracht zonder de laatste voorwaarde.
--
-- Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

create table if not exists public.beer_photo_backup (
  beer_id uuid primary key references public.beers(id) on delete cascade,
  image_url text not null,
  replaced_by uuid references public.profiles(id),
  saved_at timestamptz not null default now()
);
alter table public.beer_photo_backup enable row level security;
-- geen policies: de originelen zijn alleen in de SQL editor (en via de functie hieronder) bereikbaar

create or replace function public.shrink_beer_photo(p_beer uuid, p_image text)
returns jsonb as $$
declare
  v_old text;
begin
  if auth.uid() is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  if p_image is null or p_image !~ '^data:image/(webp|jpeg|png);base64,' or length(p_image) < 500 or length(p_image) > 150000 then
    return jsonb_build_object('ok', false, 'reason', 'invalid');
  end if;
  select image_url into v_old from public.beers where id = p_beer for update;
  if v_old is null or length(v_old) <= 150000 then return jsonb_build_object('ok', false, 'reason', 'not_needed'); end if;
  insert into public.beer_photo_backup (beer_id, image_url, replaced_by) values (p_beer, v_old, auth.uid())
    on conflict (beer_id) do update set image_url = excluded.image_url, replaced_by = excluded.replaced_by, saved_at = now();
  update public.beers set image_url = p_image where id = p_beer;
  return jsonb_build_object('ok', true, 'was', length(v_old), 'now', length(p_image));
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public.shrink_beer_photo(uuid, text) from public, anon;
grant execute on function public.shrink_beer_photo(uuid, text) to authenticated;
