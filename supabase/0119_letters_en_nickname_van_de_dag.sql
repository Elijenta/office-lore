-- =================================================================
-- 0119 — Twee aanpassingen aan quests
--
--   🎬 One Letter Off    je mag nu een paar letters veranderen: hoogstens 3, en hoogstens de helft van de titel
--                        (Jaws mag 2 letters veranderen, Titanic 3, een titel van 2 letters maar 1)
--   🏷️ Nickname of the Day  de app kiest een persoon die al op de Nickname Wall staat; iedereen verzint een NIEUWE
--                        nickname voor die persoon (een nickname die er al staat wordt geweigerd)
--
-- Vereist 0111, 0112 en 0118. Idempotent: mag opnieuw gedraaid worden. Lopende rondes houden hun oude opdracht.
-- =================================================================

-- is `b` a few letters away from `a`: 1 to 3 swapped / added / removed (capitals and extra spaces do not count),
-- and never more than half of the starting title
create or replace function public._letters_apart(p_a text, p_b text)
returns boolean as $$
declare
  a text := lower(btrim(regexp_replace(coalesce(p_a, ''), '\s+', ' ', 'g')));
  b text := lower(btrim(regexp_replace(coalesce(p_b, ''), '\s+', ' ', 'g')));
  la int := length(a); lb int := length(b);
  prev int[]; cur int[]; i int; j int; v_max int;
begin
  if a = b or abs(la - lb) > 3 then return false; end if;
  prev := array(select generate_series(0, lb));
  for i in 1..la loop
    cur := array[i];
    for j in 1..lb loop
      cur := cur || least(prev[j + 1] + 1, cur[j] + 1, prev[j] + case when substr(a, i, 1) = substr(b, j, 1) then 0 else 1 end);
    end loop;
    prev := cur;
  end loop;
  v_max := least(3, la / 2);
  return prev[lb + 1] between 1 and v_max;
end;
$$ language plpgsql immutable;
revoke all on function public._letters_apart(text, text) from public, anon, authenticated;

update public.challenge_definitions
   set description = 'Pick a film, song, series, book or game, change a few letters of its title (at most 3) and make it funny or weird.'
 where id = 'pd_letter_swap';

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
    -- you pick the film, song, series … yourself; a few letters may change (0119): at most 3, and at most half of the title
    v_t2 := btrim(regexp_replace(coalesce(p_content->>'original', ''), '\s+', ' ', 'g'));
    v_t1 := btrim(regexp_replace(coalesce(p_content->>'title', ''), '\s+', ' ', 'g'));
    if length(v_t2) < 2 or length(v_t2) > 60 or v_t2 !~ '[[:alpha:]]' then raise exception 'Write the title you start from (2 to 60 characters)'; end if;
    if length(v_t1) < 2 or length(v_t1) > 60 or v_t1 !~ '[[:alpha:]]' then raise exception 'Write the new title (2 to 60 characters)'; end if;
    if not public._letters_apart(v_t2, v_t1) then raise exception 'Change at most 3 letters (and at most half of the title): swap, add or remove letters'; end if;
    v_text := coalesce(p_content->>'what', '');
    if v_text not in ('film', 'song', 'series', 'book', 'game', 'other') then v_text := 'other'; end if;
    v_content := jsonb_build_object('original', v_t2, 'title', v_t1, 'what', v_text, 'note', left(btrim(coalesce(p_content->>'note', '')), 100));
    v_hash := md5(lower(v_t1) || ':' || lower(v_t2));
    v_prompt := 'A few letters off: “' || v_t2 || '”';

  elsif v_kind = 'quote' then
    v_text := btrim(coalesce(p_content->>'text', ''));
    if length(v_text) < 10 or length(v_text) > 160 or array_length(regexp_split_to_array(v_text, '\s+'), 1) < 3 then raise exception 'A quote needs 10 to 160 characters and at least 3 words'; end if;
    v_content := jsonb_build_object('text', v_text);
    v_hash := md5(lower(v_text));
    v_prompt := 'A quote from “' || (a.payload->>'text') || '”';

  elsif v_kind = 'words' then
    v_text := btrim(coalesce(p_content->>'text', ''));
    if length(v_text) < 30 or length(v_text) > 400 or array_length(regexp_split_to_array(v_text, '\s+'), 1) < 8 then raise exception 'A poem needs 30 to 400 characters and at least 8 words'; end if;
    for v_i in 0..(jsonb_array_length(a.payload->'words') - 1) loop
      if position(lower(a.payload->'words'->>v_i) in lower(v_text)) = 0 then raise exception 'Use all three words: %', a.payload->>'text'; end if;
    end loop;
    v_content := jsonb_build_object('text', v_text);
    v_hash := md5(lower(v_text));
    v_prompt := 'A poem with: ' || (a.payload->>'text');

  elsif v_kind = 'sentence' then
    v_text := btrim(coalesce(p_content->>'text', ''));
    if length(v_text) < 10 or length(v_text) > 200 or array_length(regexp_split_to_array(v_text, '\s+'), 1) < 3 then raise exception 'Finish it with 10 to 200 characters and at least 3 words'; end if;
    v_content := jsonb_build_object('text', v_text);
    v_hash := md5(lower(v_text) || ':' || lower(a.payload->>'text'));
    v_prompt := a.payload->>'text';

  elsif v_kind = 'aboutme' then
    v_t1 := btrim(coalesce(p_content->>'pick', ''));
    if not (a.payload->'options') ? v_t1 then raise exception 'Pick one of the answers'; end if;
    v_options := (select jsonb_agg(o order by random()) from jsonb_array_elements_text(a.payload->'options') o);
    v_answer := jsonb_build_object('text', v_t1);
    v_hash := md5(lower(a.payload->>'text') || ':' || lower(v_t1));
    v_prompt := a.payload->>'text';

  elsif v_kind = 'dilemma' then
    v_t1 := btrim(coalesce(p_content->>'a', '')); v_t2 := btrim(coalesce(p_content->>'b', ''));
    if length(v_t1) not between 4 and 80 or length(v_t2) not between 4 and 80 then raise exception 'Each choice needs 4 to 80 characters'; end if;
    if lower(v_t1) = lower(v_t2) then raise exception 'The two choices must be different'; end if;
    if coalesce(p_content->>'pick', '') not in ('0', '1') then raise exception 'Choose which one you would pick yourself'; end if;
    v_content := jsonb_build_object('a', v_t1, 'b', v_t2);
    v_options := jsonb_build_array(v_t1, v_t2);
    v_answer := jsonb_build_object('text', case when p_content->>'pick' = '0' then v_t1 else v_t2 end);
    v_hash := md5(lower(v_t1 || '|' || v_t2));
    v_prompt := 'Would you rather…';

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

  if v_kind = 'dilemma' then insert into public.chaos_dilemmas (user_id, a, b) values (auth.uid(), v_t1, v_t2) on conflict do nothing; end if;
  perform public._complete_chaos_assignment(a.id);
  return jsonb_build_object('status', 'submitted', 'id', v_id);
end;
$$ language plpgsql security definer set search_path = public;

create or replace function public._group_payload(d public.challenge_definitions, p_key text)
returns jsonb as $$
declare
  v_kind text := split_part(d.completion, ':', 2);
  v_row jsonb;
  v_cfg jsonb := public._challenge_config('group_daily_rewards', '{}'::jsonb);
begin
  if v_kind = 'nickname' then
    -- 0119: a person who is already on the Nickname Wall; everybody invents a NEW nickname for them
    select jsonb_build_object('person', q.person, 'text', 'Invent a NEW nickname for ' || q.person || '. Already on the Wall: ' || array_to_string(q.nicks[1:6], ', '))
      into v_row
      from (select n.person_real_name as person, array_agg(n.nickname order by n.created_at) as nicks
              from public.nicknames n where n.status = 'Actief' group by n.person_real_name
              order by md5(n.person_real_name || p_key) limit 1) q;
    if v_row is null then
      select jsonb_build_object('text', 'Invent a nickname for: ' || p.text) into v_row
        from public.chaos_prompts p where p.kind = 'group_nickname' and p.is_active order by md5(p.id::text || p_key) limit 1;
    end if;
  elsif v_kind = 'poetry' then
    select jsonb_build_object('text', pp.prompt_text) into v_row
      from public.poetry_prompts pp where pp.is_active and pp.is_daily_eligible order by md5(pp.id::text || p_key) limit 1;
  elsif v_kind = 'emoji' then
    select jsonb_build_object('nickname_id', n.id, 'text', n.nickname) into v_row
      from public.nicknames n where n.status = 'Actief' order by md5(n.id::text || p_key) limit 1;
  elsif v_kind = 'dilemma' then
    v_row := jsonb_build_object('text', 'Three dilemmas. Pick one each, then see who thinks alike.');
  elsif v_kind = 'chaos' and d.prompt_kind = 'draw' then
    select jsonb_build_object('text', 'Draw this nickname: ' || n.nickname, 'sub', 'draw') into v_row
      from public.nicknames n where n.status = 'Actief' order by md5(n.id::text || p_key) limit 1;
  elsif v_kind = 'chaos' then
    select jsonb_build_object('text', p.text, 'sub', 'decree') into v_row
      from public.chaos_prompts p where p.kind = 'decree_topic' and p.is_active
      order by md5(p.id::text || p_key) limit 1;
  end if;
  return coalesce(v_row, '{}'::jsonb) || jsonb_build_object(
    'winner', case when v_kind = 'dilemma' then '[]'::jsonb else coalesce(v_cfg->'winner', '[]'::jsonb) end,
    'min_participants', coalesce((v_cfg->>'min_participants')::int, 2));
end;
$$ language plpgsql stable security definer set search_path = public;

create or replace function public._ensure_group_round(p_assignment uuid)
returns public.group_daily_rounds as $$
declare
  a public.challenge_assignments;
  r public.group_daily_rounds;
  v_q jsonb; v_ans jsonb; v_kind text;
begin
  select * into r from public.group_daily_rounds where assignment_id = p_assignment;
  if found then return r; end if;
  perform pg_advisory_xact_lock(hashtext('group_round:' || p_assignment::text));
  select * into r from public.group_daily_rounds where assignment_id = p_assignment;
  if found then return r; end if;
  select * into a from public.challenge_assignments where id = p_assignment;
  v_kind := case when a.group_rule->>'mode' = 'avg_quiz' then 'quiz' else split_part(a.completion, ':', 2) end;
  if v_kind = 'quiz' then select g.questions, g.answers into v_q, v_ans from public._group_quiz(a.period_key) g; end if;
  if v_kind = 'dilemma' then v_q := public._group_dilemmas(a.period_key); end if;
  insert into public.group_daily_rounds (app_id, assignment_id, kind, day_key, prompt, questions, winner_lines, min_participants, starts_at, ends_at)
    values (a.app_id, a.id, v_kind, a.period_key, a.payload - 'winner' - 'min_participants', v_q,
            coalesce(a.payload->'winner', '[]'::jsonb), coalesce((a.payload->>'min_participants')::int, 2), a.starts_at, a.expires_at)
    returning * into r;
  if v_ans is not null then insert into public.group_daily_secrets (round_id, answers) values (r.id, v_ans); end if;
  return r;
end;
$$ language plpgsql security definer set search_path = public;

create or replace function public.submit_group_entry(p_round_id uuid, p_content jsonb, p_media text default null)
returns jsonb as $$
declare
  r public.group_daily_rounds;
  v_text text; v_content jsonb := '{}'::jsonb; v_media text := null; v_hash text;
  v_sub text; v_id uuid;
  v_max int := coalesce((public._challenge_config('chaos_rules', '{}'::jsonb)->>'media_max_chars')::int, 900000);
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into r from public.group_daily_rounds where id = p_round_id for update;
  if r.id is null or r.app_id <> 'officelore' then raise exception 'Unknown challenge'; end if;
  if r.status <> 'open' or r.ends_at <= now() then raise exception 'This challenge has ended'; end if;
  if r.kind = 'quiz' then raise exception 'Take the quiz instead'; end if;
  if r.kind = 'dilemma' then raise exception 'Pick your side instead'; end if;
  if exists (select 1 from public.group_daily_entries where round_id = r.id and user_id = auth.uid()) then raise exception 'You already entered'; end if;

  v_text := btrim(coalesce(p_content->>'text', p_content->>'emoji', ''));
  if r.kind = 'nickname' then
    if length(v_text) not between 2 and 30 or v_text !~ '[[:alpha:]]' then raise exception 'A nickname needs 2 to 30 characters, with letters'; end if;
    if r.prompt ? 'person' and exists (select 1 from public.nicknames n where lower(btrim(n.person_real_name)) = lower(btrim(r.prompt->>'person')) and lower(btrim(n.nickname)) = lower(v_text)) then
      raise exception 'That nickname is already on the Wall for %. Invent a new one', r.prompt->>'person'; end if;
    v_content := jsonb_build_object('text', v_text); v_hash := md5(lower(v_text));
  elsif r.kind = 'poetry' then
    if length(v_text) not between 20 and 400 then raise exception 'A poem needs 20 to 400 characters'; end if;
    if array_length(regexp_split_to_array(v_text, '\s+'), 1) < 6 then raise exception 'A poem needs at least 6 words'; end if;
    v_content := jsonb_build_object('text', v_text); v_hash := md5(lower(v_text));
  elsif r.kind = 'emoji' then
    if v_text ~ '[A-Za-z0-9]' or length(translate(v_text, chr(65039) || chr(8205) || ' ', '')) not between 1 and 5 then raise exception 'Use emoji only, at most 5'; end if;
    v_content := jsonb_build_object('emoji', v_text); v_hash := md5(v_text);
  elsif r.kind = 'chaos' then
    v_sub := r.prompt->>'sub';
    if v_sub = 'decree' then
      if length(v_text) not between 15 and 280 or array_length(regexp_split_to_array(v_text, '\s+'), 1) < 5 then raise exception 'A decree needs 15 to 280 characters and at least 5 words'; end if;
      v_content := jsonb_build_object('text', v_text); v_hash := md5(lower(v_text));
    else
      if p_media is null or p_media !~ '^data:image/(jpeg|png);base64,[A-Za-z0-9+/=]+$' then raise exception 'Add a photo first'; end if;
      if length(p_media) > v_max then raise exception 'That image is too large'; end if;
      v_media := p_media; v_content := jsonb_build_object('note', left(btrim(coalesce(p_content->>'note', '')), 120));
      v_hash := md5(substr(p_media, 1, 4000) || length(p_media));
    end if;
  end if;

  begin
    insert into public.group_daily_entries (round_id, user_id, content, media, content_hash) values (r.id, auth.uid(), v_content, v_media, v_hash) returning id into v_id;
  exception when unique_violation then
    raise exception 'Somebody already sent exactly that. Make it your own';
  end;
  perform public._group_participated(r.id, auth.uid());
  return jsonb_build_object('status', 'entered', 'id', v_id);
end;
$$ language plpgsql security definer set search_path = public;

revoke all on function public.submit_chaos(uuid, jsonb, text) from public, anon;
grant execute on function public.submit_chaos(uuid, jsonb, text) to authenticated;
revoke all on function public.submit_group_entry(uuid, jsonb, text) from public, anon;
grant execute on function public.submit_group_entry(uuid, jsonb, text) to authenticated;
revoke all on function public._group_payload(public.challenge_definitions, text) from public, anon, authenticated;

update public.challenge_definitions
   set description = 'Everyone invents a NEW nickname for a person who is already on the Nickname Wall. Then everyone votes. The best one wins.'
 where id = 'gd_nickname_of_the_day';
