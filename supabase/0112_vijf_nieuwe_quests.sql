-- =================================================================
-- 0112 — Vijf nieuwe quests
--
--   persoonlijk (Chaos Feed):
--     📜 Three Words Poem    een gedichtje met drie opgegeven woorden (de server controleert dat ze er alle drie in staan)
--     ✍️ Finish the Sentence  maak een zin af: “Deerne keek in Marijkes doos en…”
--     🙋 About Me            beantwoord een vraag over jezelf, de anderen raden jouw antwoord
--     🤔 Dilemma Maker       verzin een dilemma met twee keuzes en kies zelf, de anderen raden wat jij koos
--   groep:
--     🤔 Would You Rather    3 dilemma’s (de jouwe en die van de anderen, plus wat ik verzon): kies, en kijk wie er gelijk denkt
--     🏷️ Nickname of the Day heeft er 19 situaties bij: “Nick na zijn derde gedicht”, “Atti voor de spiegel”, …
--
-- Vereist 0111. Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

alter table public.chaos_submissions drop constraint if exists chaos_submissions_kind_check;
alter table public.chaos_submissions add constraint chaos_submissions_kind_check
  check (kind in ('decree', 'draw', 'safari', 'photographer', 'tiny', 'impostor', 'emoji', 'five', 'court', 'brew', 'rhyme', 'swap', 'quote', 'words', 'sentence', 'aboutme', 'dilemma'));
alter table public.group_daily_rounds drop constraint if exists group_daily_rounds_kind_check;
alter table public.group_daily_rounds add constraint group_daily_rounds_kind_check
  check (kind in ('nickname', 'poetry', 'emoji', 'chaos', 'quiz', 'dilemma'));

-- the dilemmas people wrote (and a few of mine); a Would You Rather round takes three of them
create table if not exists public.chaos_dilemmas (
  id serial primary key,
  user_id uuid references public.profiles(id),          -- null = from the app itself
  a text not null,
  b text not null,
  is_active boolean not null default true,
  used_at date,
  created_at timestamptz not null default now(),
  unique (a, b)
);
alter table public.chaos_dilemmas enable row level security;     -- server side only

insert into public.chaos_prompts (kind, text) values
  ('poem_word', 'biceps'),
  ('poem_word', 'doos'),
  ('poem_word', 'kerstman'),
  ('poem_word', 'spiegel'),
  ('poem_word', 'abt'),
  ('poem_word', 'tripel'),
  ('poem_word', 'vulpen'),
  ('poem_word', 'gedicht'),
  ('poem_word', 'kat'),
  ('poem_word', 'koekje'),
  ('poem_word', 'zetel'),
  ('poem_word', 'haard'),
  ('poem_word', 'sneeuw'),
  ('poem_word', 'glühwein'),
  ('poem_word', 'adventskalender'),
  ('poem_word', 'pakjesavond'),
  ('poem_word', 'koffiemachine'),
  ('poem_word', 'printer'),
  ('poem_word', 'deadline'),
  ('poem_word', 'vergadering'),
  ('poem_word', 'ijskast'),
  ('poem_word', 'kussen'),
  ('poem_word', 'pantoffel'),
  ('poem_word', 'trampoline'),
  ('poem_word', 'pannenkoek'),
  ('poem_word', 'frietkot'),
  ('poem_word', 'regenjas'),
  ('poem_word', 'ballon'),
  ('poem_word', 'paraplu'),
  ('poem_word', 'kerstboom'),
  ('poem_word', 'rendier'),
  ('poem_word', 'cadeau'),
  ('poem_word', 'boekenrek'),
  ('poem_word', 'tapijt'),
  ('poem_word', 'bril'),
  ('poem_word', 'snor'),
  ('poem_word', 'fiets'),
  ('poem_word', 'spaghetti'),
  ('poem_word', 'pyjama'),
  ('poem_word', 'mop'),
  ('poem_word', 'snurken'),
  ('poem_word', 'bierviltje'),
  ('poem_word', 'pintje'),
  ('poem_word', 'kroeg'),
  ('poem_word', 'taart'),
  ('poem_word', 'droom'),
  ('poem_word', 'wolk'),
  ('poem_word', 'ridder'),
  ('poem_word', 'draak'),
  ('poem_word', 'kasteel'),
  ('poem_word', 'gitaar'),
  ('poem_word', 'karaoke'),
  ('poem_word', 'sjaal'),
  ('poem_word', 'kachel'),
  ('poem_word', 'wekker'),
  ('poem_word', 'pluche'),
  ('poem_word', 'knuffel'),
  ('poem_word', 'slaapzak'),
  ('poem_word', 'trapladder'),
  ('poem_word', 'kaarsje'),
  ('poem_word', 'speculaas'),
  ('poem_word', 'vuurwerk'),
  ('poem_word', 'nieuwjaar'),
  ('poem_word', 'tosti'),
  ('poem_word', 'soep'),
  ('poem_word', 'kabouter'),
  ('poem_word', 'schaats'),
  ('poem_word', 'bloemkool'),
  ('sentence_start', 'Atti keek in Marijkes doos en…'),
  ('sentence_start', 'Nick las zijn gedicht voor en plots…'),
  ('sentence_start', 'Atti spande zijn biceps aan en…'),
  ('sentence_start', 'Toen de Abt 12 op was, besloot Eli…'),
  ('sentence_start', 'De kerstman klopte aan en zei…'),
  ('sentence_start', 'Niemand wist dat Atti in het geheim…'),
  ('sentence_start', 'Midden in de nacht hoorde Eli een geluid in de keuken en…'),
  ('sentence_start', 'Het gedicht van Atti eindigde met…'),
  ('sentence_start', 'Toen Nick zijn fiets parkeerde in het hopin punt…'),
  ('sentence_start', 'Op de kerstmarkt zag Nick een…'),
  ('sentence_start', 'Het enige wat je nooit mag doen bij een Tripel is…'),
  ('sentence_start', 'Dat de printer stuk was, kwam doordat…'),
  ('sentence_start', 'Als Atti de baas was, dan…'),
  ('sentence_start', 'Eli opende de koelkast en vond…'),
  ('sentence_start', 'Het geheim van de koekjesdoos was…'),
  ('sentence_start', 'Na drie Abtjes begon Nick te…'),
  ('sentence_start', 'Plots stond de kerstman in de living en…'),
  ('sentence_start', 'Atti bestelde een Icetea en…'),
  ('sentence_start', 'Het begon allemaal toen Atti…'),
  ('sentence_start', 'Hete Heidi heeft net een date gehad en…'),
  ('sentence_start', 'Stille Patrick zag een duif en…'),
  ('sentence_start', 'De cafébazin van de Pelikaan zag Atti en…'),
  ('sentence_start', 'Nick arriveerde in zijn Aygo en…'),
  ('sentence_start', 'Als ik 1 dag iemand anders kon zijn dan…'),
  ('sentence_start', 'Marijkes doos bleek vol te zitten met…'),
  ('sentence_start', 'Nick keek in de spiegel en zag…'),
  ('sentence_start', 'Eli dronk reeds 5 glaasjes bubbels en…'),
  ('sentence_start', 'Plots stond Hot Marijke voor Atti zijn bureau en…'),
  ('about_me', 'Wat zou ik nooit meer willen opgeven?||Bier||Koffie||Chocolade||Mijn gsm'),
  ('about_me', 'Hoe begin ik mijn ochtend?||Koffie||Snoozen||Sporten||Scrollen'),
  ('about_me', 'Mijn ideale vrijdagavond:||In het café||Zetel en serie||Uit eten||Spelletjesavond'),
  ('about_me', 'Wat doe ik met het laatste koekje?||Opeten||Delen||Verstoppen||Doen alsof ik het niet zie'),
  ('about_me', 'Welke kerstfilm kijk ik elk jaar?||Home Alone||Love Actually||Die Hard||Geen enkele'),
  ('about_me', 'Mijn favoriete seizoen:||Lente||Zomer||Herfst||Winter'),
  ('about_me', 'Mijn gevaarlijkste gewoonte op kantoor:||Te veel koffie||Te lang praten||Snacks stelen||Bijnamen bedenken'),
  ('about_me', 'Als ik een dier was:||Kat||Hond||Koe||Uil'),
  ('about_me', 'Mijn kerstritueel:||Glühwein||Gezelschapsspel||Te veel eten||Slapen'),
  ('about_me', 'Hoe laat ga ik slapen?||Voor 22u||Rond middernacht||Na 1u||Wanneer de serie stopt'),
  ('about_me', 'Mijn superkracht:||Onzichtbaar zijn||Vliegen||Gedachten lezen||Nooit moe worden'),
  ('about_me', 'Wat bestel ik in de kroeg?||Een Tripel||Een pils||Een cocktail||Iets zonder alcohol'),
  ('about_me', 'Mijn slechtste eigenschap:||Te laat komen||Koppig zijn||Te veel praten||Alles uitstellen'),
  ('about_me', 'Wat zou ik doen met een miljoen?||Reizen||Een huis kopen||Alles opdrinken||Weggeven'),
  ('about_me', 'Wat is mijn reactie op een kapotte printer?||Zuchten||Lachen||Trappen tegen de printer||Iemand anders bellen'),
  ('about_me', 'Mijn favoriete snack:||Chips||Chocolade||Kaas||Fruit'),
  ('about_me', 'Op een feestje ben ik:||De DJ||Aan de bar||In de keuken||Al naar huis'),
  ('about_me', 'Mijn favoriete tijd van de dag:||Ochtend||Middag||Avond||Nacht'),
  ('about_me', 'Ik ben het best in:||Grappen maken||Dingen organiseren||Luisteren||Eten'),
  ('about_me', 'Wat is mijn gsm-gewoonte?||Altijd stil||Altijd luid||Altijd leeg||Altijd kwijt'),
  ('about_me', 'Mijn winterplan:||Skiën||Zetel en plaid||Kerstmarkt||Winterslaap'),
  ('about_me', 'Wat zeg ik het vaakst?||“Eén pintje nog”||“Ik ben er bijna”||“Dat meen je niet”||“Wat eten we?”'),
  ('group_nickname', 'Nick na zijn derde gedicht'),
  ('group_nickname', 'Atti voor de spiegel'),
  ('group_nickname', 'Eli als de Abt 12 op is'),
  ('group_nickname', 'Atti die zijn biceps aanspant'),
  ('group_nickname', 'Nick die per ongeluk op “allen beantwoorden” klikt'),
  ('group_nickname', 'Eli om zeven uur ’s ochtends'),
  ('group_nickname', 'Nick bij het openen van een adventsdeurtje'),
  ('group_nickname', 'Atti die Marijkes doos opent'),
  ('group_nickname', 'Nick na zijn 4e Tripel'),
  ('group_nickname', 'Eli die niet weet welke wijn ze moet kiezen bij haar pasta'),
  ('group_nickname', 'Atti die een gedicht voorleest'),
  ('group_nickname', 'Eli en de kerstman op het dak'),
  ('group_nickname', 'Eli die wordt geholpen door Geniepige Gerard met de printer'),
  ('group_nickname', 'Atti die gastheer speelt maar de gasten zelf pizza laat bereiden'),
  ('group_nickname', 'Eli die haar koekjes verstopt'),
  ('group_nickname', 'Nick met een kerstmuts op de vergadering'),
  ('group_nickname', 'Het trio op weg naar de Pelikaan'),
  ('group_nickname', 'Eli en Nick die zebradrinken'),
  ('group_nickname', 'Atti die het vriendschapsverzoek van de cafébazin van de Pelikaan accepteert')
on conflict (kind, text) do nothing;

-- an earlier version of this file had other texts for six situations: take those away
delete from public.chaos_prompts where kind = 'group_nickname' and text in ('Eli na haar vierde Tripel','Nick op maandagochtend','Nick die de printer repareert','Atti die de afwas ontdekt','De drie samen in een kleine lift','Atti die het laatste pintje bestelt');
delete from public.chaos_prompts where kind = 'sentence_start' and text in ('Deerne keek in Marijkes doos en…','Toen de adventskalender openging, zat er…','Na drie pintjes begon Nick te…','De allerlaatste woorden van het gedicht waren…','Op de vloer van de keuken lag…','De buren dachten dat…','Elke vrijdag om vijf uur…','Het ergste aan sneeuw is…','Als ik één dag Abt Lord was…','Het kerstdiner liep mis toen…','Niemand vertrouwde de nieuwe koffiemachine omdat…');

insert into public.chaos_dilemmas (a, b) values
  ('Nooit meer Abt 12', 'Elke dag een gedicht van Atti'),
  ('Een week lang enkel kerstliedjes horen', 'Een week lang geen muziek'),
  ('Altijd te vroeg komen', 'Altijd te laat komen'),
  ('Elke dag pannenkoeken', 'Elke dag frietjes'),
  ('Nooit meer koffie', 'Nooit meer bier'),
  ('Elke vergadering in pyjama', 'Elke vergadering staand'),
  ('Sneeuw in juli', 'Zon in december'),
  ('Een week zonder gsm', 'Een week zonder zetel'),
  ('Elke dag dezelfde outfit', 'Elke dag een nieuwe kleur'),
  ('Alleen nog fluisteren', 'Alleen nog roepen'),
  ('Elke ochtend een kerstmuts dragen', 'Elke avond een bijnaam krijgen'),
  ('Een Tripel zonder schuim', 'Een pint met enkel schuim'),
  ('Nooit meer sneeuw', 'Nooit meer zon'),
  ('De kerstman als buur', 'De Abt Lord als buur'),
  ('Elke dag een nieuw gedicht schrijven', 'Elke dag een gedicht horen'),
  ('Nooit meer haast hebben', 'Nooit meer moe zijn'),
  ('Een dag lang geen enkele bijnaam gebruiken', 'Een dag lang enkel bijnamen gebruiken'),
  ('Je koffiemok altijd vol', 'Je bierglas altijd vol'),
  ('Een kerstdiner met de buren', 'Een kerstdiner met je collega’s'),
  ('Elke vrijdag karaoke', 'Elke vrijdag pubquiz'),
  ('Een huisdier dat kan praten', 'Een huisdier dat kan koken'),
  ('Altijd het laatste koekje krijgen', 'Altijd de eerste pint krijgen'),
  ('Elke dag in de rij staan', 'Elke dag een klein beetje regen'),
  ('Nooit meer een vergadering', 'Nooit meer een reply-all'),
  ('Altijd de waarheid zeggen', 'Altijd een beetje overdrijven'),
  ('Elk nummer in je hoofd meezingen', 'Elke droom onthouden'),
  ('Op een tropisch eiland vastzitten met Nick', 'Op een tropisch eiland vastzitten met Atti'),
  ('Een gedicht schrijven over je baas', 'Een lied zingen voor je baas'),
  ('Elke dag soep', 'Elke dag tosti')
on conflict (a, b) do nothing;

-- three dilemmas for a day: what people wrote and nobody has seen yet first, then what is left of mine
create or replace function public._group_dilemmas(p_key text)
returns jsonb as $$
declare
  v_ids int[];
  v_out jsonb;
begin
  select array_agg(x.id) into v_ids from (
    select d.id from public.chaos_dilemmas d where d.is_active
    order by (d.used_at is not null), (d.user_id is null), d.used_at, md5(d.id::text || p_key) limit 3) x;
  select jsonb_agg(jsonb_build_object('a', d.a, 'b', d.b, 'by', p.display_name) order by array_position(v_ids, d.id)) into v_out
    from public.chaos_dilemmas d left join public.profiles p on p.id = d.user_id where d.id = any (v_ids);
  update public.chaos_dilemmas set used_at = current_date where id = any (v_ids);
  return coalesce(v_out, '[]'::jsonb);
end;
$$ language plpgsql security definer set search_path = public;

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

create or replace function public._chaos_payload(d public.challenge_definitions, p_user uuid, p_key text)
returns jsonb as $$
declare
  v_kind text := split_part(d.completion, ':', 2);
  v_row jsonb;
begin
  if d.completion = 'auto' then return '{}'::jsonb; end if;
  if d.completion like 'group:%' then return public._group_payload(d, p_key); end if;
  if v_kind = 'words' then
    select jsonb_build_object('words', to_jsonb(array_agg(w.text)), 'text', array_to_string(array_agg(w.text), ', ')) into v_row
      from (select p.text from public.chaos_prompts p where p.kind = 'poem_word' and p.is_active order by md5(p.id::text || p_user::text || p_key) limit 3) w;
  elsif v_kind = 'aboutme' then
    select jsonb_build_object('text', split_part(p.text, '||', 1), 'options', to_jsonb(string_to_array(substr(p.text, strpos(p.text, '||') + 2), '||'))) into v_row
      from public.chaos_prompts p where p.kind = 'about_me' and p.is_active order by md5(p.id::text || p_user::text || p_key) limit 1;
  elsif v_kind in ('draw', 'emoji', 'brew', 'rhyme', 'quote') then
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

create or replace function public._group_round_json(r public.group_daily_rounds, p_uid uuid)
returns jsonb as $$
declare
  a public.challenge_assignments;
  v_entries jsonb;
begin
  select * into a from public.challenge_assignments where id = r.assignment_id;
  if r.status = 'open' then
    v_entries := case when r.kind = 'quiz' then '[]'::jsonb
      when r.kind = 'dilemma' then case when exists (select 1 from public.group_daily_entries m where m.round_id = r.id and m.user_id = p_uid)     -- you see how the others chose once you chose yourself
        then coalesce((select jsonb_agg(jsonb_build_object('id', e.id, 'user_id', e.user_id, 'content', e.content, 'mine', e.user_id = p_uid) order by e.created_at)
                       from public.group_daily_entries e where e.round_id = r.id), '[]'::jsonb) else '[]'::jsonb end
      else coalesce((
      select jsonb_agg(jsonb_build_object('id', e.id, 'content', e.content, 'has_media', e.media is not null, 'mine', e.user_id = p_uid)
                       order by md5(e.id::text || p_uid::text))
      from public.group_daily_entries e where e.round_id = r.id), '[]'::jsonb) end;
  else
    v_entries := coalesce((
      select jsonb_agg(jsonb_build_object('id', e.id, 'user_id', e.user_id, 'content', e.content, 'has_media', e.media is not null,
                                          'score', e.score, 'duration_ms', e.duration_ms,
                                          'votes', (select count(*) from public.group_daily_votes v where v.entry_id = e.id),
                                          'winner', exists (select 1 from public.group_daily_winners w where w.round_id = r.id and w.user_id = e.user_id))
                       order by e.score desc nulls last, e.duration_ms, (select count(*) from public.group_daily_votes v where v.entry_id = e.id) desc, e.created_at)
      from public.group_daily_entries e where e.round_id = r.id), '[]'::jsonb);
  end if;
  return jsonb_build_object(
    'id', r.id, 'assignment_id', r.assignment_id, 'kind', r.kind, 'day_key', r.day_key, 'prompt', r.prompt, 'questions', r.questions,
    'status', r.status, 'starts_at', r.starts_at, 'ends_at', r.ends_at, 'entry_count', r.entry_count, 'vote_count', r.vote_count,
    'min_participants', r.min_participants, 'no_winner_reason', r.no_winner_reason,
    'reward', jsonb_build_object('participation', coalesce(a.reward->'lines', '[]'::jsonb), 'winner', r.winner_lines),
    'participants', coalesce((
      select jsonb_agg(jsonb_build_object('user_id', m.user_id, 'entered', exists (select 1 from public.group_daily_participants p where p.round_id = r.id and p.user_id = m.user_id))
                       order by pr.display_name)
      from public.app_memberships m join public.profiles pr on pr.id = m.user_id
      where m.app_id = 'officelore' and m.is_active), '[]'::jsonb),
    'my_entry', (select jsonb_build_object('id', e.id, 'content', e.content, 'has_media', e.media is not null, 'score', e.score, 'duration_ms', e.duration_ms)
                 from public.group_daily_entries e where e.round_id = r.id and e.user_id = p_uid),
    'my_vote', (select v.entry_id from public.group_daily_votes v where v.round_id = r.id and v.voter_id = p_uid),
    'quiz_started_at', (select t.started_at from public.group_daily_attempts t where t.round_id = r.id and t.user_id = p_uid),
    'entries', v_entries,
    'winners', coalesce((select jsonb_agg(w.user_id) from public.group_daily_winners w where w.round_id = r.id), '[]'::jsonb),
    'winner_claimed', (select w.claimed_at is not null from public.group_daily_winners w where w.round_id = r.id and w.user_id = p_uid)
  );
end;
$$ language plpgsql stable security definer set search_path = public;

create or replace function public._finalize_group_round(p_round uuid)
returns void as $$
declare
  r public.group_daily_rounds;
  v_top int; v_top_ms int;
begin
  select * into r from public.group_daily_rounds where id = p_round for update;
  if r.id is null or r.status <> 'open' or r.ends_at > now() then return; end if;

  if r.entry_count < r.min_participants then
    update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now(),
      no_winner_reason = 'Not enough entries: at least ' || r.min_participants || ' are needed for a winner.' where id = r.id;
    return;
  end if;

  if r.kind = 'dilemma' then
    update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now(),
      no_winner_reason = 'Nothing to win here: this one is about who thinks alike.' where id = r.id;
    return;
  end if;

  if r.kind = 'quiz' then
    select max(e.score) into v_top from public.group_daily_entries e where e.round_id = r.id;
    if coalesce(v_top, 0) <= 0 then
      update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now(), no_winner_reason = 'Nobody scored a point.' where id = r.id;
      return;
    end if;
    select min(e.duration_ms) into v_top_ms from public.group_daily_entries e where e.round_id = r.id and e.score = v_top;
    insert into public.group_daily_winners (round_id, user_id, entry_id)
      select r.id, e.user_id, e.id from public.group_daily_entries e where e.round_id = r.id and e.score = v_top and e.duration_ms = v_top_ms;
  else
    select max(c) into v_top from (select count(*) as c from public.group_daily_votes v where v.round_id = r.id group by v.entry_id) q;
    if coalesce(v_top, 0) < 1 then
      update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now(), no_winner_reason = 'Nobody voted.' where id = r.id;
      return;
    end if;
    insert into public.group_daily_winners (round_id, user_id, entry_id)
      select r.id, e.user_id, e.id from public.group_daily_entries e
      where e.round_id = r.id and (select count(*) from public.group_daily_votes v where v.entry_id = e.id) = v_top;
  end if;
  update public.group_daily_rounds set status = 'finalized', finalized_at = now(), updated_at = now() where id = r.id;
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

create or replace function public.vote_group_entry(p_round_id uuid, p_entry_id uuid)
returns jsonb as $$
declare
  r public.group_daily_rounds;
  e public.group_daily_entries;
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into r from public.group_daily_rounds where id = p_round_id for update;
  if r.id is null or r.app_id <> 'officelore' then raise exception 'Unknown challenge'; end if;
  if r.status <> 'open' or r.ends_at <= now() then raise exception 'Voting has ended'; end if;
  if r.kind in ('quiz', 'dilemma') then raise exception 'There is nothing to vote on'; end if;
  select * into e from public.group_daily_entries where id = p_entry_id and round_id = r.id;
  if e.id is null then raise exception 'Unknown entry'; end if;
  if e.user_id = auth.uid() then raise exception 'You cannot vote for yourself'; end if;
  begin
    insert into public.group_daily_votes (round_id, voter_id, entry_id) values (r.id, auth.uid(), e.id);
  exception when unique_violation then
    raise exception 'You already voted';
  end;
  update public.group_daily_rounds set vote_count = vote_count + 1, updated_at = now() where id = r.id;
  return jsonb_build_object('status', 'voted');
end;
$$ language plpgsql security definer set search_path = public;

-- Would You Rather: three picks, 0 or 1 for each dilemma
create or replace function public.submit_group_dilemma(p_round_id uuid, p_picks jsonb)
returns jsonb as $$
declare
  r public.group_daily_rounds;
  v_id uuid; v_i int;
begin
  if not public.is_app_member('officelore') then raise exception 'Access denied'; end if;
  select * into r from public.group_daily_rounds where id = p_round_id for update;
  if r.id is null or r.app_id <> 'officelore' or r.kind <> 'dilemma' then raise exception 'Unknown challenge'; end if;
  if r.status <> 'open' or r.ends_at <= now() then raise exception 'This challenge has ended'; end if;
  if exists (select 1 from public.group_daily_entries where round_id = r.id and user_id = auth.uid()) then raise exception 'You already chose'; end if;
  if coalesce(jsonb_typeof(p_picks), '') <> 'array' or jsonb_array_length(p_picks) <> jsonb_array_length(r.questions) then raise exception 'Choose one for every dilemma'; end if;
  for v_i in 0..(jsonb_array_length(p_picks) - 1) loop
    if p_picks->>v_i not in ('0', '1') then raise exception 'Choose one for every dilemma'; end if;
  end loop;
  insert into public.group_daily_entries (round_id, user_id, content) values (r.id, auth.uid(), jsonb_build_object('picks', p_picks)) returning id into v_id;
  perform public._group_participated(r.id, auth.uid());
  return jsonb_build_object('status', 'entered', 'id', v_id);
end;
$$ language plpgsql security definer set search_path = public;

insert into public.challenge_definitions
  (id, type, category, title, description, difficulty, event_type, target, requirements, reward_from_difficulty, reward_key, completion, prompt_kind, icon, requires, audience) values
  ('pd_poem_words', 'personal_daily', 'poetry', 'Three Words Poem', 'Write a short poem that uses all three words the app gives you.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:words', null, '📜', null, 'everyone'),
  ('pd_finish_sentence', 'personal_daily', 'chaos', 'Finish the Sentence', 'Finish the sentence the app starts. The funniest ending wins the feed.', 'easy', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:sentence', 'sentence_start', '✍️', null, 'everyone'),
  ('pd_about_me', 'personal_daily', 'chaos', 'About Me', 'Answer a question about yourself. The others try to predict your answer.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:aboutme', 'about_me', '🙋', null, 'everyone'),
  ('pd_dilemma_maker', 'personal_daily', 'chaos', 'Dilemma Maker', 'Invent a dilemma with two choices and pick your own answer. The others guess it, and it may come back in Would You Rather.', 'normal', 'chaos_submitted', 1, '{}', false, 'chaos_rewards', 'chaos:dilemma', null, '🤔', null, 'everyone')
on conflict (id) do update set
  category = excluded.category, title = excluded.title, description = excluded.description, difficulty = excluded.difficulty, event_type = excluded.event_type,
  reward_key = excluded.reward_key, completion = excluded.completion, prompt_kind = excluded.prompt_kind, icon = excluded.icon,
  requires = excluded.requires, is_active = true;

insert into public.challenge_definitions
  (id, type, category, title, description, difficulty, event_type, target, requirements, reward_from_difficulty, completion, icon, requires, audience, pick_weight) values
  ('gd_would_you_rather', 'group_daily', 'social', 'Would You Rather', 'Three dilemmas. Pick one each, then see who thinks alike.', 'normal', 'group_entry', 1, '{}', false, 'group:dilemma', '🤔', null, 'everyone', 2)
on conflict (id) do update set
  title = excluded.title, description = excluded.description, event_type = excluded.event_type, completion = excluded.completion,
  icon = excluded.icon, requires = excluded.requires, is_active = true;
update public.challenge_definitions set pick_weight = 2 where id = 'gd_nickname_of_the_day';
-- Emoji Lore describes a nickname: it belongs with the nickname quests (new quests only; today's stay as they are)
update public.challenge_definitions set category = 'nickname' where id = 'pd_emoji_lore';
-- Battle had only one quest: these are duels of wits, so they go there (new quests only)
update public.challenge_definitions set category = 'battle' where id in ('pd_the_impostor', 'pd_five_seconds');

do $$
declare t text; v_new text[] := array['pd_poem_words', 'pd_finish_sentence', 'pd_about_me', 'pd_dilemma_maker'];
begin
  foreach t in array array['character_outfit_sets', 'pet_outfits', 'nickname_frames', 'poem_backgrounds'] loop
    execute format($f$
      update public.%I x set sources = x.sources || coalesce((
          select jsonb_agg(jsonb_build_object('def', n, 'chance', (select (e->>'chance')::numeric from jsonb_array_elements(x.sources) e where e->>'def' = 'pd_royal_decree')))
          from unnest($1) n where not exists (select 1 from jsonb_array_elements(x.sources) e where e->>'def' = n)), '[]'::jsonb)
        where exists (select 1 from jsonb_array_elements(x.sources) e where e->>'def' = 'pd_royal_decree')$f$, t) using v_new;
  end loop;
end $$;

revoke all on function public._group_dilemmas(text) from public, anon, authenticated;
revoke all on function public.submit_chaos(uuid, jsonb, text) from public, anon;
grant execute on function public.submit_chaos(uuid, jsonb, text) to authenticated;
revoke all on function public.submit_group_dilemma(uuid, jsonb) from public, anon;
grant execute on function public.submit_group_dilemma(uuid, jsonb) to authenticated;
revoke all on function public.submit_group_entry(uuid, jsonb, text) from public, anon;
grant execute on function public.submit_group_entry(uuid, jsonb, text) to authenticated;
revoke all on function public.vote_group_entry(uuid, uuid) from public, anon;
grant execute on function public.vote_group_entry(uuid, uuid) to authenticated;
revoke all on function public._chaos_payload(public.challenge_definitions, uuid, text) from public, anon, authenticated;
revoke all on function public._group_payload(public.challenge_definitions, text) from public, anon, authenticated;
revoke all on function public._ensure_group_round(uuid) from public, anon, authenticated;
revoke all on function public._group_round_json(public.group_daily_rounds, uuid) from public, anon, authenticated;
revoke all on function public._finalize_group_round(uuid) from public, anon, authenticated;
