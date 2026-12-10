-- =================================================================
-- 0125 — Taproom-reviews: een kaartje na elke sessie
--
-- Als iemand een sessie in de Taproom toevoegt, ligt er in de brievenbus van elke deelnemer een kaartje:
--   * de biertjes             1-10
--   * sfeer en gezelligheid   1-10
--   * de beste drinker van de avond (een van de anderen aan tafel, optioneel)
-- Wie het invult, ziet bij die sessie op de tafel het menukaartje met de scores van de anderen, en het gemiddelde ligt op tafel.
--
-- Het kaartje zelf wordt niet verstuurd of opgeslagen: de app toont het voor elke recente sessie waar jij bij zat en waarvoor je nog niets invulde.
-- Enkel de review wordt bewaard. Eén per persoon per sessie. Je kan enkel je eigen review toevoegen of aanpassen, enkel voor een sessie waar je
-- deelnemer was, en je "beste drinker" moet iemand anders van diezelfde sessie zijn.
--
-- Additief + idempotent: mag opnieuw. Raakt de Perfect Pour-stemmen niet aan.
-- =================================================================

create table if not exists public.beer_session_reviews (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.beer_sessions(id) on delete cascade,
  user_id uuid not null references public.profiles(id),
  beer_score int not null check (beer_score between 1 and 10),
  vibe_score int not null check (vibe_score between 1 and 10),
  best_drinker_id uuid references public.profiles(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (session_id, user_id),
  check (best_drinker_id is null or best_drinker_id <> user_id)
);
create index if not exists beer_session_reviews_session_idx on public.beer_session_reviews (session_id);

alter table public.beer_session_reviews enable row level security;

drop policy if exists "Session reviews: read" on public.beer_session_reviews;
create policy "Session reviews: read" on public.beer_session_reviews for select to authenticated
  using (public.is_app_member('officelore'));

drop policy if exists "Session reviews: only own review may be added" on public.beer_session_reviews;
create policy "Session reviews: only own review may be added" on public.beer_session_reviews for insert to authenticated
  with check (
    user_id = auth.uid() and public.is_app_member('officelore')
    and exists (select 1 from public.beer_session_participants p where p.session_id = beer_session_reviews.session_id and p.user_id = auth.uid())
    and (best_drinker_id is null or exists (select 1 from public.beer_session_participants p2
                                             where p2.session_id = beer_session_reviews.session_id and p2.user_id = best_drinker_id))
  );

drop policy if exists "Session reviews: only own review may be changed" on public.beer_session_reviews;
create policy "Session reviews: only own review may be changed" on public.beer_session_reviews for update to authenticated
  using (user_id = auth.uid() and public.is_app_member('officelore'))
  with check (
    user_id = auth.uid() and public.is_app_member('officelore')
    and (best_drinker_id is null or exists (select 1 from public.beer_session_participants p2
                                             where p2.session_id = beer_session_reviews.session_id and p2.user_id = best_drinker_id))
  );

drop policy if exists "Session reviews: only own review may be removed" on public.beer_session_reviews;
create policy "Session reviews: only own review may be removed" on public.beer_session_reviews for delete to authenticated
  using (user_id = auth.uid() and public.is_app_member('officelore'));

grant select, insert, update, delete on public.beer_session_reviews to authenticated;

do $$ begin
  begin
    alter publication supabase_realtime add table public.beer_session_reviews;
  exception when duplicate_object then null;
  end;
end $$;
