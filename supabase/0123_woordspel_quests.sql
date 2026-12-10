-- =================================================================
-- 0123 — ✏️ Woordspel-quests: zes nieuwe dagelijkse quests voor wie van gedichten en woordspelletjes houdt + een weekly
--
--   persoonlijk (Poëzie):
--     🌸 Haiku Break         een haiku (precies 3 regels) over een onderwerp
--     🎩 Limerick Night      een limerick (5 regels, AABBA) over een onderwerp
--     🔤 Acronym Attack      maak van een woord (BIER) een zin: elk woord begint met de volgende letter
--     🅰️ Alliteration Alley  een zin waarin (bijna) elk woord met dezelfde letter begint
--   persoonlijk (Chaos):
--     😏 Pun Intended        een woordgrap met een opgegeven woord erin
--     💥 Word Smash          plak twee woorden aan elkaar tot één nieuw woord en leg uit wat het betekent
--   weekly:
--     🖋️ The Wordsmith       voltooi 3 woordspel-quests in één week
--
-- Alles is één nieuw soort chaos-inzending ('wordplay'); de server controleert de regels van elke vorm opnieuw
-- (3 regels, 5 regels, beginletters, het opgegeven woord, de aansluiting van het nieuwe woord). Elke inzending komt in de Chaos Feed.
-- De beloning is die van de andere chaos-quests (easy / normal). Poëzie-outfits, -kaders en -achtergronden kunnen er ook uit vallen.
--
-- Vereist 0112 en 0119 (submit_chaos) en 0052 (weeklies). Additief + idempotent: mag opnieuw gedraaid worden.
-- Draai je later 0112 of 0119 opnieuw, voer dit bestand dan ook weer uit.
-- =================================================================

alter table public.chaos_submissions drop constraint if exists chaos_submissions_kind_check;
alter table public.chaos_submissions add constraint chaos_submissions_kind_check
  check (kind in ('decree', 'draw', 'safari', 'photographer', 'tiny', 'impostor', 'emoji', 'five', 'court', 'brew', 'rhyme', 'swap', 'quote', 'words', 'sentence', 'aboutme', 'dilemma', 'wordplay'));

-- ---- de opdrachten --------------------------------------------------------------------------------------------
insert into public.chaos_prompts (kind, text)
select 'haiku_topic', t from unnest(array[
  'Monday morning', 'the last sip of beer', 'a broken printer', 'the first snow', 'the office plant', 'a long meeting', 'the Tripel',
  'a rainy bike ride', 'Friday at five', 'a quiet kitchen', 'the coffee machine', 'lost headphones', 'an empty fridge', 'the Abt Lord',
  'a surprise cake', 'winter evenings', 'a late train', 'a stubborn jar lid', 'the Poetry Wall', 'Sunday evening']) t
on conflict (kind, text) do nothing;

insert into public.chaos_prompts (kind, text)
select 'limerick_topic', t from unnest(array[
  'a cat who loved beer', 'Nick and the printer', 'Atti and the thermostat', 'a lost umbrella', 'the Abt Lord''s crown', 'a very slow lift',
  'the fridge thief', 'Santa on a bike', 'a talking cow', 'a sleepy dragon', 'the office quiz', 'a wobbly chair', 'the last cookie',
  'a soggy sandwich', 'a snoring neighbour', 'a pigeon with a plan']) t
on conflict (kind, text) do nothing;

insert into public.chaos_prompts (kind, text)
select 'acronym_word', t from unnest(array[
  'BIER', 'TRIPEL', 'KOFFIE', 'MAANDAG', 'POEZIE', 'KERST', 'HAARD', 'SNOR', 'DOOS', 'FRIET', 'DRAAK', 'WINTER', 'PRINTER', 'PAKJE',
  'GEDICHT', 'LEGENDE', 'KROEG', 'SPIEGEL', 'CHAOS', 'BRIEF', 'ABT', 'LORE', 'QUEST', 'KOEKJE']) t
on conflict (kind, text) do nothing;

insert into public.chaos_prompts (kind, text)
select 'alliteration_letter', t from unnest(array[
  'B|a big bad beer', 'D|a dragon at dinner', 'F|a fox on a Friday', 'G|a grumpy giant', 'K|a cat in the kitchen', 'M|a Monday meeting',
  'P|a pirate party', 'S|a sleepy snowman', 'T|a tiny Tripel', 'W|a wizard in winter', 'H|a happy hedgehog', 'L|a lazy lion',
  'R|a rainy road trip', 'V|a very vain vampire', 'C|a cosy campfire', 'Z|a zebra at the zoo']) t
on conflict (kind, text) do nothing;

insert into public.chaos_prompts (kind, text)
select 'pun_word', t from unnest(array[
  'doos', 'kat', 'bier', 'printer', 'kerstman', 'koffie', 'spiegel', 'pintje', 'vergadering', 'snor', 'paraplu', 'pannenkoek', 'tripel',
  'gedicht', 'fiets', 'pyjama', 'kerstboom', 'thermostaat', 'zetel', 'koekje', 'deadline', 'wekker', 'pakjesavond', 'frietkot']) t
on conflict (kind, text) do nothing;

insert into public.chaos_prompts (kind, text)
select 'smash_words', t from unnest(array[
  'koffie|vergadering', 'bier|kat', 'kerst|zetel', 'pannenkoek|fiets', 'snor|kroeg', 'doos|spiegel', 'pyjama|deadline', 'tripel|trampoline',
  'poëzie|pintje', 'winter|wekker', 'abt|printer', 'frietkot|sneeuw', 'haard|kerstboom', 'paraplu|koekje', 'koe|kussen', 'drama|pantoffel']) t
on conflict (kind, text) do nothing;

-- ---- de opdracht die je krijgt: _chaos_payload kent het nieuwe soort (de functie wordt ter plekke aangepast) ------
do $$
declare v_def text;
begin
  select pg_get_functiondef('public._chaos_payload(public.challenge_definitions, uuid, text)'::regprocedure) into v_def;
  if position('''wordplay''' in v_def) = 0 then
    if position(E'  v_row jsonb;\nbegin' in v_def) = 0 or position('  elsif v_kind = ''aboutme'' then' in v_def) = 0 then
      raise exception '_chaos_payload looks different than expected. Run 0112 first.';
    end if;
    v_def := replace(v_def, E'  v_row jsonb;\nbegin', E'  v_row jsonb; v_mode text;\nbegin');
    v_def := replace(v_def, '  elsif v_kind = ''aboutme'' then', $f$  elsif v_kind = 'wordplay' then
    v_mode := case d.prompt_kind when 'haiku_topic' then 'haiku' when 'limerick_topic' then 'limerick' when 'acronym_word' then 'acronym'
                when 'alliteration_letter' then 'alliteration' when 'pun_word' then 'pun' when 'smash_words' then 'smash' end;
    select case v_mode
             when 'acronym' then jsonb_build_object('text', upper(p.text), 'mode', v_mode)
             when 'alliteration' then jsonb_build_object('text', upper(split_part(p.text, '|', 1)), 'theme', split_part(p.text, '|', 2), 'mode', v_mode)
             when 'smash' then jsonb_build_object('text', split_part(p.text, '|', 1) || ' + ' || split_part(p.text, '|', 2),
                                                  'words', jsonb_build_array(split_part(p.text, '|', 1), split_part(p.text, '|', 2)), 'mode', v_mode)
             else jsonb_build_object('text', p.text, 'mode', v_mode) end into v_row
      from public.chaos_prompts p where p.kind = d.prompt_kind and p.is_active and v_mode is not null
      order by md5(p.id::text || p_user::text || p_key) limit 1;
  elsif v_kind = 'aboutme' then$f$);
    execute v_def;
  end if;
end $$;

-- ---- het insturen: submit_chaos controleert de regels van elke vorm (ook ter plekke aangepast) ------------------
do $$
declare v_def text;
begin
  select pg_get_functiondef('public.submit_chaos(uuid, jsonb, text)'::regprocedure) into v_def;
  if position('''wordplay''' in v_def) = 0 then
    if position(E'  else\n    raise exception ''This challenge is submitted differently'';' in v_def) = 0 then
      raise exception 'submit_chaos looks different than expected. Run 0119 first.';
    end if;
    v_def := replace(v_def, E'  else\n    raise exception ''This challenge is submitted differently'';', $f$  elsif v_kind = 'wordplay' then
    declare
      v_mode text := a.payload->>'mode';
      v_lines text[]; v_k int; v_cnt int := 0; v_hit int := 0; v_w text; v_e text[]; v_ws text[]; v_word text;
    begin
      select coalesce(array_agg(btrim(x.l) order by x.n), '{}') into v_lines
        from regexp_split_to_table(coalesce(p_content->>'text', ''), E'\r?\n') with ordinality as x(l, n) where btrim(x.l) <> '';
      v_text := btrim(coalesce(p_content->>'text', ''));

      if v_mode = 'haiku' then
        if cardinality(v_lines) <> 3 then raise exception 'A haiku has exactly 3 lines'; end if;
        for v_k in 1..3 loop
          if length(v_lines[v_k]) not between 4 and 60 then raise exception 'Each line needs 4 to 60 characters'; end if;
        end loop;
        v_text := array_to_string(v_lines, E'\n');
        v_prompt := 'A haiku about “' || (a.payload->>'text') || '”';

      elsif v_mode = 'limerick' then
        if cardinality(v_lines) <> 5 then raise exception 'A limerick has exactly 5 lines'; end if;
        for v_k in 1..5 loop
          if length(v_lines[v_k]) not between 8 and 80 then raise exception 'Each line needs 8 to 80 characters'; end if;
          v_e[v_k] := lower((regexp_match(regexp_replace(v_lines[v_k], '[^[:alnum:]]+$', ''), '([[:alnum:]]+)$'))[1]);
        end loop;
        if v_e[1] = v_e[2] or v_e[1] = v_e[5] or v_e[2] = v_e[5] then raise exception 'Lines 1, 2 and 5 must rhyme, so end them on different words'; end if;
        if v_e[3] = v_e[4] then raise exception 'Lines 3 and 4 must rhyme, so end them on different words'; end if;
        v_text := array_to_string(v_lines, E'\n');
        v_prompt := 'A limerick about “' || (a.payload->>'text') || '”';

      elsif v_mode = 'acronym' then
        v_word := lower(regexp_replace(a.payload->>'text', '[^[:alpha:]]', '', 'g'));
        v_text := btrim(regexp_replace(v_text, '\s+', ' ', 'g'));
        v_ws := regexp_split_to_array(v_text, ' ');
        if length(v_text) not between 8 and 140 then raise exception 'Use 8 to 140 characters'; end if;
        if cardinality(v_ws) <> length(v_word) then raise exception 'You need exactly % words, one for every letter of %', length(v_word), upper(v_word); end if;
        for v_k in 1..cardinality(v_ws) loop
          if lower(left(regexp_replace(v_ws[v_k], '^[^[:alnum:]]+', ''), 1)) <> substr(v_word, v_k, 1) then
            raise exception 'Word % must start with %', v_k, upper(substr(v_word, v_k, 1)); end if;
        end loop;
        v_prompt := 'Acronym: ' || upper(v_word);

      elsif v_mode = 'alliteration' then
        v_word := lower(left(a.payload->>'text', 1));
        v_text := btrim(regexp_replace(v_text, '\s+', ' ', 'g'));
        if length(v_text) not between 15 and 160 or array_length(regexp_split_to_array(v_text, ' '), 1) < 5 then raise exception 'Write a sentence of 15 to 160 characters and at least 5 words'; end if;
        for v_w in select m[1] from regexp_matches(lower(v_text), '([[:alpha:]]+)', 'g') m loop
          if length(v_w) >= 4 then v_cnt := v_cnt + 1; if left(v_w, 1) = v_word then v_hit := v_hit + 1; end if; end if;
        end loop;
        if v_cnt < 4 then raise exception 'Use at least 4 longer words (4 letters or more)'; end if;
        if v_hit * 4 < v_cnt * 3 then raise exception 'Almost every longer word must start with %', upper(v_word); end if;
        v_prompt := 'Every word with ' || upper(v_word) || ': ' || (a.payload->>'theme');

      elsif v_mode = 'pun' then
        v_word := lower(a.payload->>'text');
        v_text := btrim(regexp_replace(v_text, '\s+', ' ', 'g'));
        if length(v_text) not between 15 and 200 or array_length(regexp_split_to_array(v_text, ' '), 1) < 4 then raise exception 'A pun needs 15 to 200 characters and at least 4 words'; end if;
        if position(v_word in lower(v_text)) = 0 then raise exception 'Use the word: %', a.payload->>'text'; end if;
        v_prompt := 'A pun with “' || (a.payload->>'text') || '”';

      elsif v_mode = 'smash' then
        v_t1 := btrim(regexp_replace(coalesce(p_content->>'name', ''), '\s+', '', 'g'));
        v_t2 := btrim(coalesce(p_content->>'meaning', ''));
        if length(v_t1) not between 3 and 30 or v_t1 !~ '^[[:alpha:]-]+$' then raise exception 'The new word needs 3 to 30 letters, without spaces'; end if;
        if length(v_t2) not between 10 and 140 then raise exception 'Explain the word in 10 to 140 characters'; end if;
        if lower(left(v_t1, 2)) <> lower(left(a.payload->'words'->>0, 2)) then raise exception 'Start the new word like %', a.payload->'words'->>0; end if;
        if lower(right(v_t1, 2)) <> lower(right(a.payload->'words'->>1, 2)) then raise exception 'End the new word like %', a.payload->'words'->>1; end if;
        if lower(v_t1) in (lower(a.payload->'words'->>0), lower(a.payload->'words'->>1)) then raise exception 'Make a new word'; end if;
        v_content := jsonb_build_object('name', v_t1, 'meaning', v_t2, 'a', a.payload->'words'->>0, 'b', a.payload->'words'->>1, 'mode', v_mode);
        v_hash := md5(lower(v_t1) || ':' || lower(v_t2));
        v_prompt := 'Word smash: ' || (a.payload->>'text');
      else
        raise exception 'This wordplay is not available';
      end if;

      if v_mode <> 'smash' then
        v_content := jsonb_build_object('text', v_text, 'mode', v_mode);
        v_hash := md5(lower(v_text));
      end if;
    end;

  else
    raise exception 'This challenge is submitted differently';$f$);
    execute v_def;
  end if;
end $$;

-- ---- de quests ---------------------------------------------------------------------------------------------------
insert into public.challenge_definitions
  (id, type, category, title, description, difficulty, event_type, target, requirements, reward_from_difficulty, reward_key, completion, prompt_kind, icon, requires, audience) values
  ('pd_haiku', 'personal_daily', 'poetry', 'Haiku Break', 'Write a haiku about the topic the app gives you: exactly 3 lines. 5-7-5 syllables is the classic, but only the 3 lines are checked.', 'easy', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:wordplay', 'haiku_topic', '🌸', null, 'everyone'),
  ('pd_limerick', 'personal_daily', 'poetry', 'Limerick Night', 'Write a limerick of 5 lines about the topic the app gives you. Lines 1, 2 and 5 rhyme, lines 3 and 4 rhyme.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:wordplay', 'limerick_topic', '🎩', null, 'everyone'),
  ('pd_acronym', 'personal_daily', 'poetry', 'Acronym Attack', 'The app gives you a word, like BIER. Write a sentence with one word for every letter, in order: Beer Is Everyone''s Remedy.', 'easy', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:wordplay', 'acronym_word', '🔤', null, 'everyone'),
  ('pd_alliteration', 'personal_daily', 'poetry', 'Alliteration Alley', 'Write a sentence where (almost) every word starts with the letter the app gives you, about the theme it picks.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:wordplay', 'alliteration_letter', '🅰️', null, 'everyone'),
  ('pd_pun', 'personal_daily', 'chaos', 'Pun Intended', 'Make a pun, a play on words, that uses the word the app gives you. The worse, the better.', 'easy', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:wordplay', 'pun_word', '😏', null, 'everyone'),
  ('pd_word_smash', 'personal_daily', 'chaos', 'Word Smash', 'Smash two words into one new word (start like the first, end like the second) and explain what it means.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:wordplay', 'smash_words', '💥', null, 'everyone')
on conflict (id) do update set
  category = excluded.category, title = excluded.title, description = excluded.description, difficulty = excluded.difficulty, event_type = excluded.event_type,
  reward_key = excluded.reward_key, completion = excluded.completion, prompt_kind = excluded.prompt_kind, icon = excluded.icon,
  requires = excluded.requires, is_active = true;

-- the weekly: the same engine as Agent of Chaos, but it only counts the wordplay quests
update public.challenge_config set value = value || '{
      "pw_wordsmith": [ {"kind":"player_xp","amount":35}, {"kind":"mystery","amount":1,"chance":0.30} ]
   }'::jsonb
 where key = 'weekly_rewards';

insert into public.challenge_definitions
  (id, type, category, title, description, difficulty, event_type, target, requirements, reward_from_difficulty, reward_key, completion, icon, requires, audience, weekly_tier, parts, distinct_by, unit) values
  ('pw_wordsmith', 'personal_weekly', 'poetry', 'The Wordsmith', 'Complete 3 wordplay quests this week: haiku, limerick, acronym, alliteration, pun or word smash.', 'normal', 'chaos_completed', 3, '{}', false, 'weekly_rewards', 'auto', '🖋️', null, 'everyone', 'normal',
     '[{"key":"wordplay","label":"Wordplay quests","events":["chaos_completed"],"requirements":{"eq_kind":"wordplay"},"target":3}]'::jsonb, null, 'quests')
on conflict (id) do update set
  category = excluded.category, title = excluded.title, description = excluded.description, difficulty = excluded.difficulty, event_type = excluded.event_type,
  target = excluded.target, requirements = excluded.requirements, reward_key = excluded.reward_key, icon = excluded.icon, requires = excluded.requires,
  weekly_tier = excluded.weekly_tier, parts = excluded.parts, distinct_by = excluded.distinct_by, unit = excluded.unit, is_active = true;

-- outfits, frames and backgrounds: the poetry quests can drop what Poet for a Day drops (a bit less often), The Wordsmith what Poet Laureate drops;
-- the chaos ones drop what Royal Decree drops
do $$
declare t text;
begin
  foreach t in array array['character_outfit_sets', 'pet_outfits', 'nickname_frames', 'poem_backgrounds'] loop
    execute format($f$
      update public.%1$I x set sources = x.sources || coalesce((
          select jsonb_agg(jsonb_build_object('def', n.id, 'chance', round(((select (e->>'chance')::numeric from jsonb_array_elements(x.sources) e where e->>'def' = n.src)) * n.factor, 3)))
          from (values ('pd_haiku', 'pd_poet_for_a_day', 0.6), ('pd_limerick', 'pd_poet_for_a_day', 0.6), ('pd_acronym', 'pd_poet_for_a_day', 0.6), ('pd_alliteration', 'pd_poet_for_a_day', 0.6),
                       ('pw_wordsmith', 'pw_poet_laureate', 1.0), ('pd_pun', 'pd_royal_decree', 1.0), ('pd_word_smash', 'pd_royal_decree', 1.0)) as n(id, src, factor)
          where exists (select 1 from jsonb_array_elements(x.sources) e where e->>'def' = n.src)
            and not exists (select 1 from jsonb_array_elements(x.sources) e where e->>'def' = n.id)), '[]'::jsonb)
        where x.sources <> '[]'::jsonb$f$, t);
  end loop;
end $$;

revoke all on function public.submit_chaos(uuid, jsonb, text) from public, anon;
grant execute on function public.submit_chaos(uuid, jsonb, text) to authenticated;
revoke all on function public._chaos_payload(public.challenge_definitions, uuid, text) from public, anon, authenticated;
