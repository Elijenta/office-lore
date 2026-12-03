-- =================================================================
-- 0121 — 🤍 De witte kat: een ultra zeldzame pet + zijn outfits
--
--   * Nieuwe pet "White Cat" (kat-wit). Hij doet MEE met de gewone pet-worp (2-8% per claim + pity), maar telt veel minder
--     zwaar mee dan de andere pets (pet_species.drop_weight 0.15 tegenover 1): bij een gelukte worp is hij maar zelden de
--     pet die valt. Heb je alle andere pets al, dan is hij de enige die nog kan vallen, en dan is de kans op een gelukte
--     worp ook kleiner (de kans wordt vermenigvuldigd met het gewicht van wat je nog mist, max. 1): dus ultra zeldzaam.
--     In een Mystery Reward telt hij als legendary, dus alleen in de zeldzaamste worp.
--   * Heb je de witte kat, dan kunnen zijn outfits droppen, uit dezelfde quests als de outfits van de gewone kat:
--       kat-wit-battle     Battle Gear    (epic)       Battle-quests
--       kat-wit-chaos      Chaos Wizard   (rare)       Chaos-quests
--       kat-wit-poet       Poets Quill    (rare)       poëzie-quests
--       kat-wit-legendary  Royal Gown     (legendary)  de allermoeilijkste quests (zoals de Legendary Guardian)
--     De bronnen en de pity worden gekopieerd van de outfits van de gewone kat / Dobermann, dus de juiste categorie.
--   * Afbeeldingen: art/pet-images/kat-wit-*.webp (index.html heeft ze al).
--
-- Bijstellen kan achteraf: select value from challenge_config where key = 'pet_drops';
-- Vereist 0078 en 0088 (Mystery boxes). Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

alter table public.pet_species add column if not exists rarity text not null default 'common';
alter table public.pet_species add column if not exists drop_weight numeric not null default 1 check (drop_weight > 0);
alter table public.pet_species drop constraint if exists pet_species_rarity_check;
alter table public.pet_species add constraint pet_species_rarity_check check (rarity in ('common', 'rare', 'epic', 'legendary'));

insert into public.pet_species (id, name, hint, sort_order, rarity, drop_weight) values
  ('kat-wit', 'White Cat', 'An ultra rare white cat.', 15, 'legendary', 0.15)
on conflict (id) do update set name = excluded.name, hint = excluded.hint, sort_order = excluded.sort_order, rarity = excluded.rarity, drop_weight = excluded.drop_weight, is_active = true;

-- the outfits of the White Cat: same quests and the same pity as the matching looks of the Cat (the Legendary like the Dobermann's)
insert into public.pet_outfits (id, species_id, family, name, rarity, unlock_kind, sources, pity_after, hint, sort_order) values
  ('kat-wit-standaard', 'kat-wit', 'standaard', 'Classic', 'common', 'standard', '[]'::jsonb, null, 'Comes with your White Cat.', 15)
on conflict (id) do update set species_id = excluded.species_id, family = excluded.family, name = excluded.name, rarity = excluded.rarity,
  unlock_kind = excluded.unlock_kind, sources = excluded.sources, pity_after = excluded.pity_after, hint = excluded.hint, sort_order = excluded.sort_order, is_active = true;

insert into public.pet_outfits (id, species_id, family, name, rarity, unlock_kind, sources, pity_after, hint, sort_order)
select 'kat-wit-' || m.family, 'kat-wit', m.family, m.name, m.rarity, 'random_drop', o.sources, o.pity_after, m.hint, m.sort_order
from (values
  ('battle',    'kat-battle',          'Battle Gear',  'epic',      'A rare drop from Battle quests.',        115),
  ('chaos',     'kat-chaos',           'Chaos Wizard', 'rare',      'Drops from Chaos quests.',               135),
  ('poet',      'kat-poet',            'Poets Quill',  'rare',      'Drops from poetry quests.',              145),
  ('legendary', 'dobermann-legendary', 'Royal Gown',   'legendary', 'A rare drop from the hardest quests.',   905)
) as m(family, copy_of, name, rarity, hint, sort_order)
join public.pet_outfits o on o.id = m.copy_of
on conflict (id) do update set species_id = excluded.species_id, family = excluded.family, name = excluded.name, rarity = excluded.rarity,
  unlock_kind = excluded.unlock_kind, sources = excluded.sources, pity_after = excluded.pity_after, hint = excluded.hint, sort_order = excluded.sort_order, is_active = true;

-- the hook after every claim: the same roll as before, but the species that drops is picked by weight (the White Cat weighs little)
create or replace function public._pet_hook(p_user uuid, p_def text, p_type text)
returns jsonb as $$
declare
  v_cfg jsonb := public._challenge_config('pet_drops', '{"chance": {}, "pity_after": 8}'::jsonb);
  v_chance numeric; v_pity int; v_miss int; v_hit boolean; v_w numeric; v_pick numeric;
  v_owned text[];
  o public.pet_outfits; src jsonb; sp public.pet_species;
  v_pets jsonb := '[]'::jsonb; v_outfits jsonb := '[]'::jsonb;
begin
  select coalesce(array_agg(species_id), '{}') into v_owned from public.user_pets where user_id = p_user;

  -- 1. a new pet (any claim can drop one; the species is always one you do not own yet, rare ones weigh less)
  select coalesce(sum(s.drop_weight), 0) into v_w from public.pet_species s where s.is_active and not (s.id = any (v_owned));
  if v_w > 0 then
    v_chance := coalesce((v_cfg->'chance'->>p_type)::numeric, 0) * least(1, v_w);      -- only rare ones left: a smaller chance
    v_pity := nullif(v_cfg->>'pity_after', '')::int;
    insert into public.pet_pity (user_id, key) values (p_user, 'species') on conflict do nothing;
    select misses into v_miss from public.pet_pity where user_id = p_user and key = 'species' for update;
    v_hit := random() < v_chance or (v_pity is not null and v_miss + 1 >= v_pity);
    update public.pet_pity set misses = case when v_hit then 0 else v_miss + 1 end where user_id = p_user and key = 'species';
    if v_hit then
      v_pick := random() * v_w;                                                         -- a weighted pick among what you do not own
      select x.* into sp from (
        select s.*, sum(s.drop_weight) over (order by s.sort_order, s.id) as upto from public.pet_species s
        where s.is_active and not (s.id = any (v_owned))) x
        where x.upto >= v_pick order by x.upto limit 1;
      insert into public.user_pets (user_id, species_id, source) values (p_user, sp.id, coalesce(p_def, p_type)) on conflict do nothing;
      if found then v_pets := v_pets || jsonb_build_object('id', sp.id, 'name', sp.name); end if;
    end if;
  end if;

  -- 2. clothes linked to this quest, for a pet you owned BEFORE this claim
  if p_def is not null then
    for o in select po.* from public.pet_outfits po join public.pet_species s on s.id = po.species_id
             where po.is_active and s.is_active and po.unlock_kind = 'random_drop' and po.species_id = any (v_owned) order by po.sort_order loop
      select e into src from jsonb_array_elements(o.sources) e where e->>'def' = p_def limit 1;
      continue when src is null;
      continue when exists (select 1 from public.user_pet_outfits u where u.user_id = p_user and u.outfit_id = o.id);
      v_chance := coalesce((src->>'chance')::numeric, 0);
      insert into public.pet_pity (user_id, key) values (p_user, 'o:' || o.id) on conflict do nothing;
      select misses into v_miss from public.pet_pity where user_id = p_user and key = 'o:' || o.id for update;
      v_hit := random() < v_chance or (o.pity_after is not null and v_miss + 1 >= o.pity_after);
      update public.pet_pity set misses = case when v_hit then 0 else v_miss + 1 end where user_id = p_user and key = 'o:' || o.id;
      if v_hit then
        insert into public.user_pet_outfits (user_id, outfit_id, source) values (p_user, o.id, p_def) on conflict do nothing;
        if found then v_outfits := v_outfits || jsonb_build_object('id', o.id, 'name', o.name, 'species_id', o.species_id); end if;
      end if;
    end loop;
  end if;
  return jsonb_build_object('pets', v_pets, 'outfits', v_outfits);
end;
$$ language plpgsql security definer set search_path = public;
revoke all on function public._pet_hook(uuid, text, text) from public, anon, authenticated;

-- in a Mystery Reward a species counts with ITS rarity (it was always 'common'), so the White Cat only turns up in the rarest roll.
-- The box function is long and has been rewritten many times: it is changed in place, and a second run changes nothing.
do $$
declare v_def text;
begin
  select pg_get_functiondef('public.open_mystery_box(uuid)'::regprocedure) into v_def;
  if position('''common''::text as rarity' in v_def) > 0 then
    execute replace(v_def, '''common''::text as rarity', 's.rarity');
  elsif position('s.rarity' in v_def) = 0 then
    raise exception 'open_mystery_box looks different than expected: the White Cat would drop like a normal pet from a Mystery Reward. Run 0088 first.';
  end if;
end $$;
