-- =================================================================
-- 0124 — Terras-reviews: een kaartje na elk terrasje
--
-- Na een terrasje ligt er in de brievenbus van wie erbij was een reviewkaartje:
--   * sfeer en gezelligheid  1-10  (verplicht)
--   * de biertjes            1-10  (optioneel)
--   * het eten               1-10  (optioneel)
--   * een korte uitleg (optioneel)
-- Wie het invult, laat het terugkomen bij dat terrasje in de herinneringen, met het gemiddelde. Iedereen kan elkaars reviews lezen.
--
-- Het kaartje zelf wordt niet verstuurd of opgeslagen: de app toont het zodra een terrasje voorbij is en jij er (nog) geen review voor hebt.
-- Enkel de review zelf wordt bewaard, in deze tabel. Eén review per persoon per terrasje; je kan enkel je eigen review toevoegen of aanpassen,
-- en enkel voor een terrasje waarvoor je uitgenodigd was (of dat je zelf plande).
--
-- Additief + idempotent: mag opnieuw. Raakt de bestaande plekbeoordelingen (terrace_location_ratings) niet aan.
-- =================================================================

create table if not exists public.terrace_reviews (
  id uuid primary key default gen_random_uuid(),
  terrace_event_id uuid not null references public.terrace_events(id) on delete cascade,
  user_id uuid not null references public.profiles(id),
  vibe_score int not null check (vibe_score between 1 and 10),
  beer_score int check (beer_score between 1 and 10),
  food_score int check (food_score between 1 and 10),
  note text check (note is null or char_length(note) <= 600),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (terrace_event_id, user_id)
);
create index if not exists terrace_reviews_event_idx on public.terrace_reviews (terrace_event_id);

alter table public.terrace_reviews enable row level security;

drop policy if exists "Terrace reviews: read" on public.terrace_reviews;
create policy "Terrace reviews: read" on public.terrace_reviews for select to authenticated
  using (public.is_app_member('officelore'));

drop policy if exists "Terrace reviews: only own review may be added" on public.terrace_reviews;
create policy "Terrace reviews: only own review may be added" on public.terrace_reviews for insert to authenticated
  with check (
    user_id = auth.uid() and public.is_app_member('officelore')
    and exists (select 1 from public.terrace_events e
                 where e.id = terrace_event_id
                   and (auth.uid() = any (e.invited_user_ids) or e.created_by_user_id = auth.uid()))
  );

drop policy if exists "Terrace reviews: only own review may be changed" on public.terrace_reviews;
create policy "Terrace reviews: only own review may be changed" on public.terrace_reviews for update to authenticated
  using (user_id = auth.uid() and public.is_app_member('officelore'))
  with check (user_id = auth.uid() and public.is_app_member('officelore'));

drop policy if exists "Terrace reviews: only own review may be removed" on public.terrace_reviews;
create policy "Terrace reviews: only own review may be removed" on public.terrace_reviews for delete to authenticated
  using (user_id = auth.uid() and public.is_app_member('officelore'));

grant select, insert, update, delete on public.terrace_reviews to authenticated;

-- realtime: een nieuwe review verschijnt meteen bij de anderen
do $$ begin
  begin
    alter publication supabase_realtime add table public.terrace_reviews;
  exception when duplicate_object then null;
  end;
end $$;
