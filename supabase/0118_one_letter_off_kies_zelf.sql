-- =================================================================
-- 0118 — One Letter Off: kies zelf wat je aanpast
--
--   Voorheen gaf de app een filmtitel. Nu kies je zelf: een film, een liedje, een serie, een boek of een spel.
--   Je typt de titel waar je van vertrekt en de nieuwe titel; de server controleert dat er precies één letter verschilt
--   (vervangen, erbij of weg). Wat je koos zit in de inzending (original, title, what, note).
--
-- Vereist 0111 + 0112. Idempotent: mag opnieuw gedraaid worden. Bestaande inzendingen en lopende opdrachten blijven werken.
-- =================================================================

update public.challenge_definitions
   set description = 'Pick a film, song, series, book or game, change exactly one letter of its title and make it funny or weird.',
       prompt_kind = null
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
    -- you pick the film, song, series … yourself (0118); the server only checks that the two titles are exactly one letter apart
    v_t2 := btrim(regexp_replace(coalesce(p_content->>'original', ''), '\s+', ' ', 'g'));
    v_t1 := btrim(regexp_replace(coalesce(p_content->>'title', ''), '\s+', ' ', 'g'));
    if length(v_t2) < 2 or length(v_t2) > 60 or v_t2 !~ '[[:alpha:]]' then raise exception 'Write the title you start from (2 to 60 characters)'; end if;
    if length(v_t1) < 2 or length(v_t1) > 60 or v_t1 !~ '[[:alpha:]]' then raise exception 'Write the new title (2 to 60 characters)'; end if;
    if not public._one_letter_apart(v_t2, v_t1) then raise exception 'Change exactly one letter: swap one, add one or remove one'; end if;
    v_text := coalesce(p_content->>'what', '');
    if v_text not in ('film', 'song', 'series', 'book', 'game', 'other') then v_text := 'other'; end if;
    v_content := jsonb_build_object('original', v_t2, 'title', v_t1, 'what', v_text, 'note', left(btrim(coalesce(p_content->>'note', '')), 100));
    v_hash := md5(lower(v_t1) || ':' || lower(v_t2));
    v_prompt := 'One letter off: “' || v_t2 || '”';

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

revoke all on function public.submit_chaos(uuid, jsonb, text) from public, anon;
grant execute on function public.submit_chaos(uuid, jsonb, text) to authenticated;
