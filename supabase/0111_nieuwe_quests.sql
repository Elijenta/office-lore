-- =================================================================
-- 0111 — Nieuwe Chaos-quests, zonder foto's
--
--   persoonlijk (komen in de Chaos Feed, de anderen reageren):
--     ⚖️ The Abt's Court   een belachelijke zaak: bedenk de straf
--     🍺 Invent a Beer      een bier voor een bijnaam: naam en smaak
--     🎤 Rhyme Duel         twee rijmende regels over een bijnaam
--     🎬 One Letter Off     verander precies één letter van een filmtitel (de server controleert dat het er één is)
--     🗣️ Fake Quote         een uitspraak die de eigenaar van een bijnaam zeker zou zeggen
--   groep:
--     🎨 Draw Showdown      iedereen tekent dezelfde bijnaam, daarna wordt er gestemd
--
-- Vereist 0110. Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

alter table public.chaos_submissions drop constraint if exists chaos_submissions_kind_check;
alter table public.chaos_submissions add constraint chaos_submissions_kind_check
  check (kind in ('decree', 'draw', 'safari', 'photographer', 'tiny', 'impostor', 'emoji', 'five', 'court', 'brew', 'rhyme', 'swap', 'quote'));

-- is `b` exactly one letter away from `a`: one swapped, one added or one removed (capitals and extra spaces do not count)
create or replace function public._one_letter_apart(p_a text, p_b text)
returns boolean as $$
declare
  a text := lower(btrim(regexp_replace(coalesce(p_a, ''), '\s+', ' ', 'g')));
  b text := lower(btrim(regexp_replace(coalesce(p_b, ''), '\s+', ' ', 'g')));
  la int := length(a); lb int := length(b); i int := 1;
begin
  if a = b or abs(la - lb) > 1 then return false; end if;
  while i <= least(la, lb) and substr(a, i, 1) = substr(b, i, 1) loop i := i + 1; end loop;     -- the first place they differ
  if la = lb then return substr(a, i + 1) = substr(b, i + 1); end if;                            -- one swapped
  if la > lb then return substr(a, i + 1) = substr(b, i); end if;                                -- one removed
  return substr(a, i) = substr(b, i + 1);                                                         -- one added
end;
$$ language plpgsql immutable;

insert into public.chaos_prompts (kind, text) values
  ('court_case', 'Case: The accused ate the last biscuit and put the empty packet back in the cupboard.'),
  ('court_case', 'Case: The accused replied “Reply All” to the whole company with just “thanks”.'),
  ('court_case', 'Case: The accused took a “quick” call on speaker in the middle of the office.'),
  ('court_case', 'Case: The accused microwaved fish in the shared kitchen.'),
  ('court_case', 'Case: The accused left one sip of coffee in the pot and called it fresh.'),
  ('court_case', 'Case: The accused wore socks with sandals to the Friday meeting.'),
  ('court_case', 'Case: The accused booked a meeting that could have been an email, at 8:00 sharp.'),
  ('court_case', 'Case: The accused hid the good stapler and denied everything.'),
  ('court_case', 'Case: The accused put pineapple on the communal pizza without warning.'),
  ('court_case', 'Case: The accused finished the milk and put the empty carton back in the fridge.'),
  ('court_case', 'Case: The accused claimed the best parking spot with a traffic cone.'),
  ('court_case', 'Case: The accused kept a mysterious yoghurt in the fridge for three months.'),
  ('court_case', 'Case: The accused wrote “first!” in the group chat at seven in the morning.'),
  ('court_case', 'Case: The accused drank somebody else’s Tripel and refilled the glass with water.'),
  ('court_case', 'Case: The accused announced “I am not a morning person” every single morning.'),
  ('court_case', 'Case: The accused laughed at their own joke before the punchline.'),
  ('court_case', 'Case: The accused rated every single beer a 10 out of 10.'),
  ('court_case', 'Case: The accused snoozed the fire alarm test.'),
  ('court_case', 'Case: The accused watered the office plant with leftover coffee.'),
  ('court_case', 'Case: The accused spoiled the ending of the series during lunch.'),
  ('court_case', 'Case: The accused wrote “per my last email” with a smile.'),
  ('court_case', 'Case: The accused sat in the chair that everybody knows is not yours.'),
  ('court_case', 'Case: The accused answered “let’s take this offline” in a pub.'),
  ('court_case', 'Case: The accused turned the thermostat to 30 degrees in July.'),
  ('movie_title', 'Jaws'),
  ('movie_title', 'Titanic'),
  ('movie_title', 'Shrek'),
  ('movie_title', 'Frozen'),
  ('movie_title', 'Cars'),
  ('movie_title', 'Alien'),
  ('movie_title', 'Rocky'),
  ('movie_title', 'Grease'),
  ('movie_title', 'Fargo'),
  ('movie_title', 'Heat'),
  ('movie_title', 'Home Alone'),
  ('movie_title', 'The Matrix'),
  ('movie_title', 'Toy Story'),
  ('movie_title', 'Finding Nemo'),
  ('movie_title', 'The Lion King'),
  ('movie_title', 'Batman'),
  ('movie_title', 'Spider-Man'),
  ('movie_title', 'Star Wars'),
  ('movie_title', 'Top Gun'),
  ('movie_title', 'Gladiator'),
  ('movie_title', 'Braveheart'),
  ('movie_title', 'Inception'),
  ('movie_title', 'Avatar'),
  ('movie_title', 'Madagascar'),
  ('movie_title', 'Ratatouille'),
  ('movie_title', 'Moana'),
  ('movie_title', 'Coco'),
  ('movie_title', 'Aladdin'),
  ('movie_title', 'Cinderella'),
  ('movie_title', 'Pinocchio'),
  ('movie_title', 'Bambi'),
  ('movie_title', 'Mulan'),
  ('movie_title', 'Mamma Mia'),
  ('movie_title', 'Dirty Dancing'),
  ('movie_title', 'Forrest Gump'),
  ('movie_title', 'Pulp Fiction'),
  ('movie_title', 'Casablanca'),
  ('movie_title', 'Psycho'),
  ('movie_title', 'Scarface'),
  ('movie_title', 'Taken'),
  ('movie_title', 'Speed'),
  ('movie_title', 'Twister'),
  ('movie_title', 'Dune'),
  ('movie_title', 'Joker'),
  ('movie_title', 'Barbie'),
  ('movie_title', 'Oppenheimer'),
  ('movie_title', 'Hook'),
  ('movie_title', 'Rain Man'),
  ('movie_title', 'Beetlejuice'),
  ('movie_title', 'Ghostbusters'),
  ('movie_title', 'Gremlins'),
  ('movie_title', 'Jumanji'),
  ('movie_title', 'The Mask'),
  ('movie_title', 'Elf'),
  ('movie_title', 'Notting Hill'),
  ('movie_title', 'Love Actually'),
  ('movie_title', 'Harry Potter'),
  ('movie_title', 'The Godfather'),
  ('movie_title', 'Mad Max')
on conflict (kind, text) do nothing;

create or replace function public.submit_chaos(p_assignment_id uuid, p_content jsonb, p_media text default null)
returns jsonb as $$
declare
  a public.challenge_assignments;
  v_kind text;
  v_text text;
  v_content jsonb := '{}'::jsonb;
  v_options jsonb;
  v_answer jsonb;
  v_media text := null;
  v_hash text;
  v_id uuid;
  v_max int := coalesce((public._challenge_config('chaos_rules', '{}'::jsonb)->>'media_max_chars')::int, 900000);
  v_stmts jsonb; v_fake int; v_i int;
  v_prompt text; v_t1 text; v_t2 text;
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into a from public.challenge_assignments where id = p_assignment_id for update;
  if a.id is null or a.user_id is distinct from auth.uid() then raise exception 'This is not your challenge'; end if;
  if a.completion not like 'chaos:%' then raise exception 'This challenge completes by itself'; end if;
  if a.status <> 'active' or a.expires_at <= now() then raise exception 'This challenge is no longer open'; end if;
  if exists (select 1 from public.chaos_submissions where assignment_id = a.id) then raise exception 'Already submitted'; end if;
  v_kind := split_part(a.completion, ':', 2);

  if v_kind = 'decree' then
    v_text := btrim(coalesce(p_content->>'text', ''));
    if length(v_text) < 15 or length(v_text) > 280 then raise exception 'A decree needs 15 to 280 characters'; end if;
    if array_length(regexp_split_to_array(v_text, '\s+'), 1) < 5 then raise exception 'A decree needs at least 5 words'; end if;
    v_content := jsonb_build_object('text', v_text);
    v_hash := md5(lower(v_text));

  elsif v_kind in ('safari', 'photographer', 'tiny') then
    v_media := p_media;
    v_content := jsonb_build_object('note', left(btrim(coalesce(p_content->>'note', '')), 120));
    v_hash := md5(substr(coalesce(p_media, ''), 1, 4000) || length(coalesce(p_media, '')));

  elsif v_kind = 'draw' then
    v_media := p_media;
    v_answer := jsonb_build_object('text', a.payload->>'text');
    v_options := public._chaos_options(a.payload->>'text');
    v_hash := md5(substr(coalesce(p_media, ''), 1, 4000) || length(coalesce(p_media, '')));

  elsif v_kind = 'emoji' then
    v_text := btrim(coalesce(p_content->>'emoji', ''));
    if v_text ~ '[A-Za-z0-9]' or length(translate(v_text, chr(65039) || chr(8205) || ' ', '')) not between 1 and 5 then raise exception 'Use emoji only, at most 5'; end if;
    v_content := jsonb_build_object('emoji', v_text);
    v_answer := jsonb_build_object('text', a.payload->>'text');
    v_options := public._chaos_options(a.payload->>'text');
    v_hash := md5(v_text || ':' || (a.payload->>'nickname_id'));

  elsif v_kind = 'impostor' then
    v_stmts := p_content->'statements';
    v_fake := (p_content->>'fake')::int;
    if coalesce(jsonb_typeof(v_stmts), '') <> 'array' or jsonb_array_length(v_stmts) <> 3 or coalesce(v_fake, -1) not between 0 and 2 then raise exception 'Write 3 statements and mark the false one'; end if;
    for v_i in 0..2 loop
      if length(btrim(coalesce(v_stmts->>v_i, ''))) < 8 or length(btrim(v_stmts->>v_i)) > 140 then raise exception 'Each statement needs 8 to 140 characters'; end if;
    end loop;
    if (select count(distinct lower(btrim(s))) from jsonb_array_elements_text(v_stmts) s) <> 3 then raise exception 'The 3 statements must be different'; end if;
    v_content := jsonb_build_object('statements', (select jsonb_agg(btrim(s)) from jsonb_array_elements_text(v_stmts) s));
    v_answer := jsonb_build_object('fake', v_fake);
    v_hash := md5(lower(v_content::text));

  elsif v_kind = 'court' then
    v_text := btrim(coalesce(p_content->>'text', ''));
    if length(v_text) < 10 or length(v_text) > 200 or array_length(regexp_split_to_array(v_text, '\s+'), 1) < 3 then raise exception 'A sentence needs 10 to 200 characters and at least 3 words'; end if;
    v_content := jsonb_build_object('text', v_text);
    v_hash := md5(lower(v_text));
    v_prompt := a.payload->>'text';

  elsif v_kind = 'brew' then
    v_t1 := btrim(coalesce(p_content->>'name', '')); v_t2 := btrim(coalesce(p_content->>'taste', ''));
    if length(v_t1) not between 2 and 40 or v_t1 !~ '[[:alpha:]]' then raise exception 'The beer needs a name of 2 to 40 characters'; end if;
    if length(v_t2) not between 8 and 140 then raise exception 'Describe the taste in 8 to 140 characters'; end if;
    v_content := jsonb_build_object('name', v_t1, 'taste', v_t2);
    v_hash := md5(lower(v_t1) || ':' || lower(v_t2));
    v_prompt := 'A beer for “' || (a.payload->>'text') || '”';

  elsif v_kind = 'rhyme' then
    v_t1 := btrim(coalesce(p_content->>'line1', '')); v_t2 := btrim(coalesce(p_content->>'line2', ''));
    if length(v_t1) not between 8 and 80 or length(v_t2) not between 8 and 80 then raise exception 'Each line needs 8 to 80 characters'; end if;
    if lower(regexp_replace(v_t1, '[^[:alnum:]]+$', '')) = lower(regexp_replace(v_t2, '[^[:alnum:]]+$', '')) then raise exception 'Two identical lines do not count as a rhyme'; end if;
    if lower((regexp_match(regexp_replace(v_t1, '[^[:alnum:]]+$', ''), '([[:alnum:]]+)$'))[1]) = lower((regexp_match(regexp_replace(v_t2, '[^[:alnum:]]+$', ''), '([[:alnum:]]+)$'))[1]) then
      raise exception 'End the two lines on different words that rhyme'; end if;
    v_content := jsonb_build_object('line1', v_t1, 'line2', v_t2);
    v_hash := md5(lower(v_t1 || '/' || v_t2));
    v_prompt := 'Two rhyming lines about “' || (a.payload->>'text') || '”';

  elsif v_kind = 'swap' then
    v_t1 := btrim(regexp_replace(coalesce(p_content->>'title', ''), '\s+', ' ', 'g'));
    if length(v_t1) < 2 or length(v_t1) > 60 or v_t1 !~ '[[:alpha:]]' then raise exception 'Write the new title (2 to 60 characters)'; end if;
    if not public._one_letter_apart(a.payload->>'text', v_t1) then raise exception 'Change exactly one letter: swap one, add one or remove one'; end if;
    v_content := jsonb_build_object('title', v_t1, 'note', left(btrim(coalesce(p_content->>'note', '')), 100));
    v_hash := md5(lower(v_t1) || ':' || lower(a.payload->>'text'));
    v_prompt := 'One letter off: “' || (a.payload->>'text') || '”';

  elsif v_kind = 'quote' then
    v_text := btrim(coalesce(p_content->>'text', ''));
    if length(v_text) < 10 or length(v_text) > 160 or array_length(regexp_split_to_array(v_text, '\s+'), 1) < 3 then raise exception 'A quote needs 10 to 160 characters and at least 3 words'; end if;
    v_content := jsonb_build_object('text', v_text);
    v_hash := md5(lower(v_text));
    v_prompt := 'A quote from “' || (a.payload->>'text') || '”';

  else
    raise exception 'This challenge is submitted differently';
  end if;

  if v_kind in ('safari', 'photographer', 'tiny', 'draw') then
    if v_media is null or v_media !~ '^data:image/(jpeg|png);base64,[A-Za-z0-9+/=]+$' then raise exception 'Add a photo or drawing first'; end if;
    if length(v_media) > v_max then raise exception 'That image is too large'; end if;
  end if;

  begin
    insert into public.chaos_submissions (user_id, assignment_id, definition_id, kind, prompt, content, options, media, content_hash)
      values (auth.uid(), a.id, a.definition_id, v_kind, case when v_kind in ('draw', 'emoji') then null else coalesce(v_prompt, a.payload->>'text') end, v_content, v_options, v_media, v_hash)
      returning id into v_id;
  exception when unique_violation then
    raise exception 'You already sent exactly this before. Make something new';
  end;
  if v_answer is not null then insert into public.chaos_secrets (submission_id, answer) values (v_id, v_answer); end if;

  perform public._complete_chaos_assignment(a.id);
  return jsonb_build_object('status', 'submitted', 'id', v_id);
end;
$$ language plpgsql security definer set search_path = public;

create or replace function public._chaos_payload(d public.challenge_definitions, p_user uuid, p_key text)
returns jsonb as $$
declare
  v_kind text := split_part(d.completion, ':', 2);
  v_row jsonb;
begin
  if d.completion = 'auto' then return '{}'::jsonb; end if;
  if d.completion like 'group:%' then return public._group_payload(d, p_key); end if;
  if v_kind in ('draw', 'emoji', 'brew', 'rhyme', 'quote') then
    select jsonb_build_object('nickname_id', n.id, 'text', n.nickname) into v_row
      from public.nicknames n where n.status = 'Actief' order by md5(n.id::text || p_user::text || p_key) limit 1;
  elsif d.prompt_kind is not null then
    select jsonb_build_object('text', p.text, 'verify', p.verify) into v_row
      from public.chaos_prompts p where p.kind = d.prompt_kind and p.is_active
        and (p.verify is null
             or (p.verify = 'nicknames' and (select count(*) from public.nicknames where status = 'Actief') >= 3)
             or (p.verify = 'beers' and (select count(*) from public.beers) >= 3))
      order by md5(p.id::text || p_user::text || p_key) limit 1;
  end if;
  return coalesce(v_row, '{}'::jsonb);
end;
$$ language plpgsql stable security definer set search_path = public;

create or replace function public._group_payload(d public.challenge_definitions, p_key text)
returns jsonb as $$
declare
  v_kind text := split_part(d.completion, ':', 2);
  v_row jsonb;
  v_cfg jsonb := public._challenge_config('group_daily_rewards', '{}'::jsonb);
begin
  if v_kind = 'nickname' then
    select jsonb_build_object('text', 'Invent a nickname for: ' || p.text) into v_row
      from public.chaos_prompts p where p.kind = 'group_nickname' and p.is_active order by md5(p.id::text || p_key) limit 1;
  elsif v_kind = 'poetry' then
    select jsonb_build_object('text', pp.prompt_text) into v_row
      from public.poetry_prompts pp where pp.is_active and pp.is_daily_eligible order by md5(pp.id::text || p_key) limit 1;
  elsif v_kind = 'emoji' then
    select jsonb_build_object('nickname_id', n.id, 'text', n.nickname) into v_row
      from public.nicknames n where n.status = 'Actief' order by md5(n.id::text || p_key) limit 1;
  elsif v_kind = 'chaos' and d.prompt_kind = 'draw' then
    select jsonb_build_object('text', 'Draw this nickname: ' || n.nickname, 'sub', 'draw') into v_row
      from public.nicknames n where n.status = 'Actief' order by md5(n.id::text || p_key) limit 1;
  elsif v_kind = 'chaos' then
    select jsonb_build_object('text', p.text, 'sub', 'decree') into v_row
      from public.chaos_prompts p where p.kind = 'decree_topic' and p.is_active
      order by md5(p.id::text || p_key) limit 1;
  end if;
  return coalesce(v_row, '{}'::jsonb) || jsonb_build_object(
    'winner', coalesce(v_cfg->'winner', '[]'::jsonb),
    'min_participants', coalesce((v_cfg->>'min_participants')::int, 2));
end;
$$ language plpgsql stable security definer set search_path = public;

insert into public.challenge_definitions
  (id, type, category, title, description, difficulty, event_type, target, requirements, reward_from_difficulty, reward_key, completion, prompt_kind, icon, requires, audience) values
  ('pd_abt_court', 'personal_daily', 'beer', 'The Abt''s Court', 'The Abt Lord hears a ridiculous case. Pass a sentence the court will remember.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:court', 'court_case', '⚖️', null, 'everyone'),
  ('pd_invent_beer', 'personal_daily', 'beer', 'Invent a Beer', 'Brew a new beer for the nickname the app picks: a name and how it tastes.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:brew', null, '🍺', 'nicknames_3', 'everyone'),
  ('pd_rhyme_duel', 'personal_daily', 'battle', 'Rhyme Duel', 'Write two rhyming lines about the nickname the app picks.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:rhyme', null, '🎤', 'nicknames_3', 'everyone'),
  ('pd_letter_swap', 'personal_daily', 'chaos', 'One Letter Off', 'Change exactly one letter of a famous movie title and make it funny or weird.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:swap', 'movie_title', '🎬', null, 'everyone'),
  ('pd_fake_quote', 'personal_daily', 'chaos', 'Fake Quote', 'Invent something the owner of the nickname the app picks would absolutely say.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:quote', null, '🗣️', 'nicknames_3', 'everyone')
on conflict (id) do update set
  category = excluded.category, title = excluded.title, description = excluded.description, difficulty = excluded.difficulty, event_type = excluded.event_type,
  reward_key = excluded.reward_key, completion = excluded.completion, prompt_kind = excluded.prompt_kind, icon = excluded.icon,
  requires = excluded.requires, is_active = true;

insert into public.challenge_definitions
  (id, type, category, title, description, difficulty, event_type, target, requirements, reward_from_difficulty, completion, prompt_kind, icon, requires, audience, pick_weight) values
  ('gd_draw_showdown', 'group_daily', 'chaos', 'Draw Showdown', 'Everyone draws the same nickname. Vote for the best drawing.', 'normal', 'group_entry', 1, '{}', false, 'group:chaos', 'draw', '🎨', 'nicknames_3', 'everyone', 2)
on conflict (id) do update set
  title = excluded.title, description = excluded.description, event_type = excluded.event_type, completion = excluded.completion,
  prompt_kind = excluded.prompt_kind, icon = excluded.icon, requires = excluded.requires, is_active = true;

-- the new Chaos quests also count as a source for what the older Chaos quests drop (same chance)
do $$
declare t text; v_new text[] := array['pd_abt_court', 'pd_invent_beer', 'pd_rhyme_duel', 'pd_letter_swap', 'pd_fake_quote'];
begin
  foreach t in array array['character_outfit_sets', 'pet_outfits', 'nickname_frames', 'poem_backgrounds'] loop
    execute format($f$
      update public.%I x set sources = x.sources || coalesce((
          select jsonb_agg(jsonb_build_object('def', n, 'chance', (select (e->>'chance')::numeric from jsonb_array_elements(x.sources) e where e->>'def' = 'pd_royal_decree')))
          from unnest($1) n where not exists (select 1 from jsonb_array_elements(x.sources) e where e->>'def' = n)), '[]'::jsonb)
        where exists (select 1 from jsonb_array_elements(x.sources) e where e->>'def' = 'pd_royal_decree')$f$, t) using v_new;
  end loop;
end $$;

revoke all on function public._one_letter_apart(text, text) from public, anon, authenticated;
revoke all on function public.submit_chaos(uuid, jsonb, text) from public, anon;
grant execute on function public.submit_chaos(uuid, jsonb, text) to authenticated;
revoke all on function public._chaos_payload(public.challenge_definitions, uuid, text) from public, anon, authenticated;
revoke all on function public._group_payload(public.challenge_definitions, text) from public, anon, authenticated;
