-- =================================================================
-- 0120 — Zeven nieuwe 🤝 weekly group quests
--
-- Tot nu toe waren er vijf (The Fellowship, The Gathering, The Poets, Nickname Factory, The Council).
-- Er komen er zeven bij, zodat elke week anders is. Alles werkt met de bestaande groepsregels uit 0053,
-- er is geen nieuwe logica:
--
--   👏 Standing Ovation   samen 10 reacties op de Poetry Wall (beoordelen of reageren), max. 5 per persoon
--   ⚖️ The Jury           iedereen beoordeelt minstens 3 nicknames
--   ⚔️ The Arena          iedereen doet mee aan minstens 2 Nickname Battles
--   🎭 The Chaos Crew     iedereen voltooit minstens 2 Chaos-quests
--   🏠 Full House         samen 15 Personal Dailies afwerken, max. 8 per persoon
--   🧠 Quiz Marathon      samen 6 Lore Quizzen spelen, max. 3 per persoon
--   📖 The Storytellers   iedereen voegt minstens 1 anekdote of quote toe
--
-- Elke week komen er 2 groepsquests uit de zeven hierboven plus de vijf oude (weekly_slots.group = 2).
-- Beloning per deelnemer: spelers-XP + gauntlet-fragment + kans op een Mystery, zoals de andere weeklies.
--
-- Vereist 0053 (groepsquests). Additief + idempotent: mag opnieuw gedraaid worden.
-- =================================================================

update public.challenge_config set value = value || '{
      "gw_ovation":     [ {"kind":"player_xp","amount":30}, {"kind":"gauntlet_fragments","amount":1}, {"kind":"mystery","amount":1,"chance":0.25} ],
      "gw_jury":        [ {"kind":"player_xp","amount":30}, {"kind":"gauntlet_fragments","amount":1}, {"kind":"mystery","amount":1,"chance":0.25} ],
      "gw_arena":       [ {"kind":"player_xp","amount":35}, {"kind":"gauntlet_fragments","amount":1}, {"kind":"mystery","amount":1,"chance":0.30} ],
      "gw_chaos_crew":  [ {"kind":"player_xp","amount":35}, {"kind":"gauntlet_fragments","amount":1}, {"kind":"mystery","amount":1,"chance":0.30} ],
      "gw_full_house":  [ {"kind":"player_xp","amount":35}, {"kind":"gauntlet_fragments","amount":1}, {"kind":"mystery","amount":1,"chance":0.30} ],
      "gw_quiz_marathon": [ {"kind":"player_xp","amount":30}, {"kind":"gauntlet_fragments","amount":1}, {"kind":"mystery","amount":1,"chance":0.25} ],
      "gw_storytellers": [ {"kind":"player_xp","amount":30}, {"kind":"gauntlet_fragments","amount":1}, {"kind":"mystery","amount":1,"chance":0.25} ]
   }'::jsonb
 where key = 'weekly_rewards';

insert into public.challenge_definitions
  (id, type, category, title, description, difficulty, event_type, target, requirements, reward_from_difficulty, reward_key, completion, icon, requires, audience, group_rule) values
  ('gw_ovation', 'group_weekly', 'poetry', 'Standing Ovation', 'Together: 10 reactions on the Poetry Wall, ratings or comments. One person can add at most 5, so it takes at least two of you.', 'normal', 'poem_rated', 10, '{}', false, 'weekly_rewards', 'auto', '👏', 'poems_2', 'everyone',
     '{"mode":"pool","events":["poem_rated","poem_commented"],"target":10,"per_member_max":5}'::jsonb),
  ('gw_jury', 'group_weekly', 'nickname', 'The Jury', 'Every member rates at least 3 nicknames on the Wall this week.', 'normal', 'nickname_rated', 3, '{}', false, 'weekly_rewards', 'auto', '⚖️', 'nicknames_3', 'everyone',
     '{"mode":"each","events":["nickname_rated"],"per_member":3}'::jsonb),
  ('gw_arena', 'group_weekly', 'battle', 'The Arena', 'Every member takes part in at least 2 Nickname Battles this week.', 'normal', 'battle_participated', 2, '{}', false, 'weekly_rewards', 'auto', '⚔️', 'battle_activity', 'everyone',
     '{"mode":"each","events":["battle_participated"],"per_member":2}'::jsonb),
  ('gw_chaos_crew', 'group_weekly', 'chaos', 'The Chaos Crew', 'Every member completes at least 2 Chaos challenges this week.', 'normal', 'chaos_completed', 2, '{}', false, 'weekly_rewards', 'auto', '🎭', 'nicknames_3', 'everyone',
     '{"mode":"each","events":["chaos_completed"],"per_member":2}'::jsonb),
  ('gw_full_house', 'group_weekly', 'mixed', 'Full House', 'Together: complete 15 Personal Dailies this week. One person can add at most 8, so it takes at least two of you.', 'normal', 'daily_completed', 15, '{}', false, 'weekly_rewards', 'auto', '🏠', null, 'everyone',
     '{"mode":"pool","events":["daily_completed"],"target":15,"per_member_max":8}'::jsonb),
  ('gw_quiz_marathon', 'group_weekly', 'quiz', 'Quiz Marathon', 'Together: play 6 Lore Quizzes this week. One person can add at most 3, so it takes at least two of you.', 'normal', 'quiz_completed', 6, '{}', false, 'weekly_rewards', 'auto', '🧠', 'quiz', 'everyone',
     '{"mode":"pool","events":["quiz_completed"],"target":6,"per_member_max":3}'::jsonb),
  ('gw_storytellers', 'group_weekly', 'lore', 'The Storytellers', 'Every member adds at least one anecdote or quote to the Wall this week.', 'normal', 'anecdote_added', 1, '{}', false, 'weekly_rewards', 'auto', '📖', null, 'everyone',
     '{"mode":"each","events":["anecdote_added","nickname_anecdote_added","quote_added"],"per_member":1}'::jsonb)
on conflict (id) do update set
  category = excluded.category, title = excluded.title, description = excluded.description, difficulty = excluded.difficulty, event_type = excluded.event_type,
  target = excluded.target, reward_key = excluded.reward_key, icon = excluded.icon, requires = excluded.requires, group_rule = excluded.group_rule, is_active = true;
