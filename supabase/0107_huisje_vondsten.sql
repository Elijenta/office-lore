-- =================================================================
-- 0107 — Mijn Huisje: vondsten uit quests
--
-- Bij elke quest die je claimt (eender welke) is er per groep een kans op een voorwerp voor je huisje.
-- Per groep valt er hoogstens 1 per claim, nooit iets dat je al hebt, en na een aantal claims zonder
-- is het zeker raak. Verschillende groepen kunnen bij dezelfde claim raak zijn.
--
--   groep             stuks   kans   zeker na
--   landelijke keuken   10     20%       8
--   koffiezets           3     15%      10
--   dressoirs            3     15%      10
--   fotokaders           2     15%      10
--   tapijten             3     10%      12
--   vloeren              2     20%       8
--   gamestoel            1     15%      10
--
-- Het loopt via een trigger op challenge_claims: claim_challenge zelf blijft ongewijzigd. Loopt er iets
-- mis bij het trekken, dan gaat de claim gewoon door. Een troostprijs (onafgewerkte weekly) telt niet.
--
-- Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

create table if not exists public.house_pools (
  pool text primary key,
  chance numeric not null check (chance >= 0 and chance <= 1),
  pity_after int not null check (pity_after >= 1),
  sort_order int not null default 0,
  is_active boolean not null default true
);
create table if not exists public.house_items (
  id text primary key,
  pool text not null references public.house_pools(pool),
  name text not null,
  is_active boolean not null default true
);
create table if not exists public.user_house_items (
  user_id uuid not null references public.profiles(id),
  item_id text not null references public.house_items(id),
  found_at timestamptz not null default now(),
  seen boolean not null default false,          -- al gemeld aan de vinder
  primary key (user_id, item_id)
);
create table if not exists public.house_pity (
  user_id uuid not null references public.profiles(id),
  pool text not null references public.house_pools(pool),
  misses int not null default 0,
  primary key (user_id, pool)
);
alter table public.house_pools enable row level security;
alter table public.house_items enable row level security;
alter table public.user_house_items enable row level security;
alter table public.house_pity enable row level security;                    -- geen policy: privé
-- iedereen van de app ziet wat iedereen gevonden heeft (nodig om elkaars huisje te tonen); schrijven kan alleen de database zelf
drop policy if exists "House finds: read" on public.user_house_items;
create policy "House finds: read" on public.user_house_items for select to authenticated using (public.is_app_member('officelore'));
drop policy if exists "House items: read" on public.house_items;
create policy "House items: read" on public.house_items for select to authenticated using (public.is_app_member('officelore'));
revoke insert, update, delete on public.house_pools, public.house_items, public.user_house_items, public.house_pity from anon, authenticated;

insert into public.house_pools (pool, chance, pity_after, sort_order) values
  ('keuken',   0.20,  8, 10),
  ('koffie',   0.15, 10, 20),
  ('dressoir', 0.15, 10, 30),
  ('kader',    0.15, 10, 40),
  ('tapijt',   0.10, 12, 50),
  ('vloer',    0.20,  8, 60),
  ('stoel',    0.15, 10, 70)
on conflict (pool) do update set chance = excluded.chance, pity_after = excluded.pity_after, sort_order = excluded.sort_order;

-- de id's zijn dezelfde als in huisje/huisje.js
insert into public.house_items (id, pool, name) values
  ('l-fornuis', 'keuken', 'Landelijk fornuis'), ('l-tafel', 'keuken', 'Landelijke tafel'), ('l-stoel', 'keuken', 'Linnen stoel'),
  ('l-aanrecht', 'keuken', 'Landelijk aanrecht'), ('l-stoel2', 'keuken', 'Terracotta stoel'), ('l-koelkast', 'keuken', 'Landelijke koelkast'),
  ('l-spoel', 'keuken', 'Landelijke spoelbak'), ('l-hang', 'keuken', 'Landelijke hangkast'), ('l-zit', 'keuken', 'Landelijk zithoekje'),
  ('l-oven', 'keuken', 'Landelijke ovenkast'),
  ('koffie1', 'koffie', 'Espressomachine'), ('koffie2', 'koffie', 'Filterkoffiezet'), ('koffie3', 'koffie', 'Volautomaat'),
  ('d-laag7', 'dressoir', 'Ribbeldressoir'), ('d-laag8', 'dressoir', 'Bladerdressoir'), ('d-laag9', 'dressoir', 'Landelijk dressoir'),
  ('kader2', 'kader', 'Foto: op de Abt'), ('kader3', 'kader', 'Foto: pasta-avond'),
  ('rug7', 'tapijt', 'Bloementapijt'), ('rug8', 'tapijt', 'Ruitjesmat'), ('rug9', 'tapijt', 'Maan en sterren'),
  ('floor-blokparket', 'vloer', 'Warm blokparket'), ('floor-gerookte-eik', 'vloer', 'Gerookte eik'),
  ('u-bstoel1', 'stoel', 'Gamestoel')
on conflict (id) do update set pool = excluded.pool, name = excluded.name;

create or replace function public._house_roll(p_user uuid)
returns void as $$
declare
  p public.house_pools;
  v_item text;
  v_miss int;
begin
  for p in select * from public.house_pools where is_active order by sort_order loop
    -- een willekeurig voorwerp uit deze groep dat je nog niet hebt
    select i.id into v_item from public.house_items i
      where i.pool = p.pool and i.is_active
        and not exists (select 1 from public.user_house_items u where u.user_id = p_user and u.item_id = i.id)
      order by random() limit 1;
    continue when v_item is null;
    insert into public.house_pity (user_id, pool) values (p_user, p.pool) on conflict do nothing;
    select misses into v_miss from public.house_pity where user_id = p_user and pool = p.pool for update;
    if random() < p.chance or v_miss + 1 >= p.pity_after then
      insert into public.user_house_items (user_id, item_id) values (p_user, v_item) on conflict do nothing;
      update public.house_pity set misses = 0 where user_id = p_user and pool = p.pool;
    else
      update public.house_pity set misses = v_miss + 1 where user_id = p_user and pool = p.pool;
    end if;
  end loop;
end;
$$ language plpgsql security definer set search_path = public;

create or replace function public._house_on_claim()
returns trigger as $$
begin
  if exists (select 1 from public.challenge_assignments a where a.id = new.assignment_id and a.status in ('completed', 'claimed')) then
    begin
      perform public._house_roll(new.user_id);
    exception when others then
      raise warning 'house finds skipped: %', sqlerrm;                     -- een vondst mag nooit een claim tegenhouden
    end;
  end if;
  return new;
end;
$$ language plpgsql security definer set search_path = public;

drop trigger if exists trg_house_finds on public.challenge_claims;
create trigger trg_house_finds after insert on public.challenge_claims
  for each row execute procedure public._house_on_claim();

-- wat je vond en nog niet te horen kreeg (en meteen als gemeld aanduiden)
create or replace function public.house_new_finds()
returns jsonb as $$
declare
  v_out jsonb;
begin
  if auth.uid() is null or not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  with fresh as (
    update public.user_house_items set seen = true where user_id = auth.uid() and not seen returning item_id, found_at
  )
  select coalesce(jsonb_agg(item_id order by found_at, item_id), '[]'::jsonb) into v_out from fresh;
  return v_out;
end;
$$ language plpgsql security definer set search_path = public;

revoke all on function public._house_roll(uuid) from public, anon, authenticated;
revoke all on function public._house_on_claim() from public, anon, authenticated;
revoke all on function public.house_new_finds() from public, anon;
grant execute on function public.house_new_finds() to authenticated;
