# Q4 Bones 2: many zones, factions and talk. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan
> task-by-task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Turn the one living zone into a small seamless world. Five hand-built zones linked by edges
and a world map. Zones you leave freeze and catch up when you return. Factions and opinions carry
reasons. People can be talked to, traded with, given things and asked to follow. An optional
introduction runs from Ballycastle harbour to the place of power at Brockley.

**Architecture:**
- A new `World` (rules/world/world.gd) owns the active `Zone`, the frozen zones (as their saved
  dictionaries), the world map and what the world remembers (the dead).
- The hero moves between zones by stepping off an open edge, by world-map travel, or by rowing the
  currach across the Sound.
- People gain opinions with reasons and a small goal stack (follow, stay). Conversations are content
  Resources run by `Talk`, which adds the shared choices to every person: trade, give, ask to follow.
- The iso view reads `World.active` and gains a talk panel and a world-map panel.

**Tech stack:** Godot 4.7.1, typed GDScript, GdUnit4 6.2.3, `GODOT_BIN=... scripts/test.sh`.

**Spec:** docs/superpowers/specs/2026-12-20-qud-bones-design.md (revision 4, approved by Ruairi
2026-12-20 03:14), sections 3 and 6 (Q4 row). Setting: docs/superpowers/specs/2026-12-20-island-hub-design.md
sections 6.1 to 6.6 (zones, people, opening). Research: docs/research/caves-of-qud-deep-dive.md
sections 1, 6 and 7. Ruairi gave the go-ahead on 2026-12-20 at 10:21.

## Design calls for Q4 (mine; Ruairi can overrule any of them)
1. **World map.** Rathlin: Brockley (west), Church Bay (middle), East Lighthouse (east). They are linked
   by edges: Church Bay's west edge leads to Brockley and its east edge to the East Lighthouse. Mainland:
   Ballycastle harbour (west) and Ballycastle seafront (east), linked by edges. The old tram platform
   zone is retired; its rail hounds move to the harbour.
2. **The Sound is a crossing, not a zone.** You row the currach from the slip it is moored at to the
   other slip. It takes 90 turns, and the boat stays on the far side. With no boat on your side, you
   can't cross. A walkable sea zone can come later.
3. **World-map travel** goes between zones you have visited on the same landmass, along the edge links.
   Each zone crossed costs 30 turns, and the trip is refused while anything hostile is in sight (Qud).
   Getting lost stays out, because it is random.
4. **Freezing.** Only the active zone runs. A zone you leave is stored with the time you left. When you
   return, it catches up deterministically: people with a schedule are placed where their schedule
   puts them now (the nearest free tile if that one is taken), everyone's next turn is reset to now,
   lures are cleared and intents replanned. No fights happen while frozen. Qud has no public rule for
   this, so it is our improvement (deep dive section 1).
5. **Entity ids are unique across the world.** Every layout's people and creatures get unique ids, and a
   test checks it across all zones, so a follower or an item can cross zones without a clash.
6. **Reputation (Qud's table, scaled).** The hero has a reputation with each faction, from -600 to 600.
   It adds `reputation / 6` to that faction's feeling for you. Each person also keeps opinions of
   others: `{about, value, reason, until}`, which add to the feeling while they last. A feeling is
   clamped to -100..100, and hostility keeps Q3's temperament thresholds.
   - Hurting someone gives them the opinion -100 "you hurt me" for 7 days.
   - Each of their faction who sees it gets -50 "you attacked <name>" for 7 days, and your
     reputation with that faction drops by 50 once per strike that anyone of theirs witnessed.
   - Killing someone of a faction costs 150 reputation with it whether or not anyone saw (word
     travels). The world records the death (who, by whom, where, when), and their people mention it.
   - Hover lists every reason behind a feeling, so the shift is visible.
7. **Goal stack (Q4 debt).** `Brain.goals` is a stack of `{kind: follow|stay, ...}` pushed by orders. A
   person plans in this order: a lure (sound hunters), a feared faction (flee), a hostile in sight
   (fight), a threat (flee, for "flees" people), the top goal, the schedule, then wait. A follower is
   hostile to whatever is hostile to its leader. The shown intent is still exactly what happens.
8. **Followers.** You ask in conversation. A person agrees when their feeling for you is at least 50, or
   when the conversation's own choice allows it (Maren, once you get her out of the harbour). Orders:
   follow me, wait here, go home. Followers within 6 tiles come with you over an edge or in the boat,
   arriving beside you. Party combat is not a focus: followers use the same rules as everyone.
9. **Equipment, the minimum.** `Inventory.wielded` names a carried item with a MeleeWeapon. Combat uses
   it in place of fists or natural weapons. A person given a weapon wields it if it does more damage
   than what they have. The hero has a wield action.
10. **Aetherium and trade.** Aetherium is a physical item with a `Stack` count, kept as one pouch per
    carrier. Goods have a `Commerce` value. Buying costs `ceil(value × (150 − feeling / 2) / 100)` and
    selling pays `floor(value × (50 + feeling / 2) / 100)`, with a minimum of 1 to buy and 0 to sell.
    Hover and the talk panel show the price and why ("Siobhán is wary: ×1.5"). Attributes do not
    touch prices yet.
11. **Conversations** are `ConversationDef` Resources (`content/conversations/*.tres`): nodes with text
    and choices, a few conditions and a few actions. The shared base conversation adds Trade, Give, Ask
    to follow (or the orders once they follow) and Goodbye to everyone who can talk. You must stand
    beside them, and they must not be hostile.
    - Conditions: `quest_at`, `quest_not_started`, `feeling_at_least`, `has_item`, `is_dead`, `flag`.
    - Actions: `start_quest`, `advance_quest`, `finish_quest`, `give_item`, `take_item`, `set_flag`,
      `opinion`, `follow`.
12. **Quests and secrets (Qud's XP mix).** Quests are `QuestDef` Resources with steps and an XP reward.
    Finishing by any route pays once; steps can be skipped. A secret is an entity with a `Secret` part
    that you examine. It writes a journal note and pays 25 XP once.
13. **The introduction**, "The light over Rathlin", is the only guided quest. It starts at Ballycastle
    harbour, where the System's arrival shows a green-gold light rising over Rathlin. Its steps are
    cross the Sound, reach Brockley and claim the heart, and it pays 100 XP. The heart is a tile beasts
    won't enter. You claim it by standing on it with nothing hostile beside you, which also finishes
    the quest. Brockley's guardian is a slow stone warden that hunts sound, so it can be lured with the
    noisemaker or fought.
14. **People (all invented):**
    - Maren, a ferry mechanic shut in the harbour ticket office by the rail hounds. She will follow
      if you get her out.
    - Siobhán, who runs the Boathouse at Church Bay and trades: spear, sling stones, bread, rope.
    - Cathal, as in Q3.
    - Niamh, the lighthouse keeper's assistant, kept in the lighthouse by the seal bull.
    Dev is cut from Q4 (scope).
15. **Saves split (Q4 debt).** A save is a folder holding `hero.json` and `world.json`, written the
    same way as now (temp file, then replace). A Q3 single-file save still loads into a one-zone world,
    so save compatibility is kept.
16. **Start.** The main scene starts at Ballycastle harbour at 07:50 on the morning the System came.
    `--zone=church_bay` and the other ids still work for captures and tests.

## Pre-mortem (it is two weeks on and Q4 failed: why?)
- **The hero or an item vanished crossing an edge, or duplicated on reload.** Mitigation: one
  `World.transfer` path for edges, travel and the boat, with tests for carried items, followers and
  save/load right after a crossing.
- **Frozen zones drifted:** dead people came back, or the time jumped wrongly. Mitigation: catch-up
  only moves the living, never revives; a test that leaves Church Bay for a day and returns.
- **Talk became a wall of text on a small screen.** Mitigation: at most six choices per node, each one
  line; numbered keys and clicks; the base choices always come last.
- **Reputation felt arbitrary.** Mitigation: every feeling lists its reasons on hover (call 6).
- **Scope ate the milestone.** Cut order if late: the seafront's contents (it stays an empty
  connector), Niamh's conversation, then the world-map panel (edges and the boat still work).
- **Ruairi can't judge it from his phone.** Mitigation: the gate run is also a scripted capture
  sequence, with clips posted to the thread.

## Scope check (against the pillars and non-goals)
- In scope, from the approved Q4 row: zone edges, world map, frozen zones, factions and opinions, talk,
  trade, follow, the introduction quest.
- Pillar 1: quests and secrets record deeds, and XP stays Qud's mix. Pillar 3: followers and traders use
  the same shown-intent rules. Pillar 5: hover explains feelings and prices.
- Non-goals respected: party combat is not a focus (followers keep the one rule set), no planned fight
  after the introduction (Brockley's warden can be lured past), hand-built zones, no hunger.
- Kept out: liquids and fire (Q5), building (Q6), classes on the grid (Q7), art (Q8), getting lost,
  water ritual, secrets trading.
- One thread: all three parts change zone.gd and the view, so splitting them across parallel threads
  would mostly create merge conflicts. Q5 and Q6 split more cleanly.

## Global constraints
- No randomness in rules. Insertion order everywhere; the hero wins ties, then arrival order.
- Rules objects are never Nodes, and no signals in rules/. Every public rules type round-trips
  through `to_dict()`/`from_dict()` byte for byte.
- Content ids are stable snake_case strings, validated on load and in tests.
- Shown intents stay exactly what happens. No percentage bonuses. All characters are invented, and no
  real Rathlin resident is portrayed.
- Failing tests: re-run only the failing file while fixing, and the full suite at each task's end.
- Commits use `git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit`, ending with the
  Co-Authored-By and Claude-Session lines.

## Review focus (each has a test in its owning task)
1. **Saving right after crossing an edge.** The save must hold both zones, and on reload the frozen one
   catches up to the same state as without the save. Test: `test_save_after_crossing_restores_both_zones`
   (Task 3).
2. **Stepping off an edge with no neighbour,** or onto a blocked arrival tile. The first is a plain
   "blocked"; the second arrives on the nearest free edge tile. Test:
   `test_edge_without_neighbour_blocks_and_arrival_finds_free_tile` (Task 1).
3. **Killing someone who is following you, or a trader mid-trade.** The follow goal ends, the trade
   closes, and their goods drop. Test: `test_dead_follower_and_trader_are_cleaned_up` (Task 6).
4. **Buying with too little aetherium, or giving away the wielded weapon.** The buy is refused with a
   reason, and the weapon is unwielded first. Test: `test_trade_refusals_and_unwield_on_give` (Task 7).
5. **A frozen person whose scheduled tile is a wall or is taken.** They go to the nearest free floor
   tile, never into a wall. Test: `test_catch_up_never_places_into_walls_or_people` (Task 1).

---

### Task 1: World, edges and frozen zones
**Files:** create `rules/world/world.gd`; modify `rules/world/zones.gd` (an `EDGES` table and
`build_zone(zone_id, db, minute)` without a hero), `rules/world/zone.gd` (`remove_entity`,
`place_near`, `catch_up(ticks)`); test `test/rules/world_test.gd`.
**Interfaces (produces):**
- `class_name World extends RefCounted`: `var active: Zone`, `var frozen: Dictionary` (zone id →
  `{"zone": Dictionary, "left_at": int}`), `var dead: Dictionary` (entity id → `{name, by, zone, turn}`),
  `var hero_data: Hero`, `var db: ContentDB`.
- `static func new_game(hero: Hero, db: ContentDB, zone_id: String, minute: int) -> World`.
- `func act(action: Dictionary) -> Dictionary`: passes the action to the active zone, except a `step`
  to a tile outside the grid on an edge with a neighbour, which crosses. Returns `{ok, reason, crossed}`.
- `func enter(zone_id: String, at: Vector2i) -> void`: freezes the active zone, thaws or builds the
  other one, moves the hero, carried items and followers, and catches the zone up.
- `func zone_ids() -> PackedStringArray` (built and frozen); `func to_dict()`, `static from_dict()`.
- `Zone.catch_up(to_ticks: int) -> void`, `Zone.remove_entity(eid) -> Array[Entity]` (with carried
  items), `Zone.place_near(e, at) -> bool` (nearest free walkable tile, by distance then row order).
- `Zones.EDGES := {"church_bay": {"west": "brockley", "east": "east_light"}, ...}`; arrival keeps the
  coordinate along the edge, clamped, on the opposite side.
**Tests:** `test_step_off_west_edge_enters_brockley_on_its_east_edge`,
`test_edge_without_neighbour_blocks_and_arrival_finds_free_tile`,
`test_returning_thaws_the_same_zone_not_a_new_one`,
`test_frozen_church_bay_catches_up_cathal_to_his_schedule` (leave at 06:10, return at 12:30: Cathal at
the harbour wall), `test_catch_up_never_places_into_walls_or_people`,
`test_carried_items_cross_with_the_hero`, `test_entity_ids_unique_across_all_zones`.

### Task 2: World map travel and the currach
**Files:** modify `rules/world/world.gd`, `rules/world/zones.gd` (`MAP` positions and landmass);
create `rules/world/parts/boat.gd` (registered as `Boat`) and `content/blueprints/currach.tres`; test
`test/rules/world_travel_test.gd`.
**Interfaces:** `World.travel_options() -> Array` (`[{zone, name, turns, ok, reason}]`);
`World.travel(zone_id) -> Dictionary`; the zone action `{"type": "row", "boat": id}` when the hero is
beside a boat at a slip, which `World.act` turns into a crossing. `Boat.moored_at: String` (zone id).
**Tests:** `test_travel_needs_a_visited_zone_on_the_same_land`, `test_travel_refused_with_hostile_in_sight`,
`test_travel_costs_30_turns_a_zone`, `test_rowing_moves_hero_and_boat_to_the_far_slip`,
`test_no_boat_no_crossing`.

### Task 3: Saves split into hero and world
**Files:** modify `rules/save/save_store.gd` (`save_world(dir, hero, streams, world)` and
`load_world(dir, db)`); test `test/rules/save_test.gd`.
**Interfaces:** writes `<dir>/hero.json` and `<dir>/world.json`, each with `"version": 2`. Each file
goes to a temp file first; a failed write leaves the old one. `load_world` returns
`{ok, hero, rng, world}`. An old single-file `save_game` file loads as a one-zone world.
**Tests:** `test_save_after_crossing_restores_both_zones`, `test_world_save_is_byte_identical_after_reload`,
`test_q3_single_file_save_still_loads`, `test_failed_world_write_keeps_the_old_save`.

### Task 4: Reputation, opinions and the remembered dead
**Files:** modify `rules/hero/hero.gd` (`reputation`), `rules/world/parts/brain.gd` (`opinions`;
an old save's `feelings` load as opinions), `rules/world/factions.gd` (`feeling`, `reasons`),
`rules/world/zone.gd` (`hurt`, `_on_killed` write opinions, reputation and `World.dead`); test
`test/rules/factions_test.gd`.
**Interfaces:** `Factions.reasons(zone, a, b) -> PackedStringArray` (for example "Islanders: -50 (you
struck Cathal)" and "Cathal: -100, you hurt me, 6 days left"). `Brain.add_opinion(about, value, reason,
until)` and `Brain.opinion_of(about, now) -> int`. `Hero.change_reputation(faction, amount, reason)`,
which records a deed.
**Tests:** `test_striking_cathal_angers_him_and_shifts_islanders`, `test_unseen_strike_costs_no_reputation`,
`test_opinions_expire_after_seven_days`, `test_killing_an_islander_costs_150_and_is_remembered_across_zones`
(another islander's talk mentions it after a crossing and a reload), `test_feeling_reasons_are_listed`.

### Task 5: Goal stack, followers and wielding
**Files:** modify `rules/world/parts/brain.gd` (`goals`), `rules/world/zone.gd` (`_plan` order,
`wield` action), `rules/world/parts/inventory.gd` (`wielded`), `rules/world/combat.gd` (`weapon` reads
the wielded item), `rules/world/factions.gd` (followers share the leader's enemies); test
`test/rules/followers_test.gd`.
**Interfaces:** `Brain.push_goal(goal: Dictionary)`, `Brain.top_goal() -> Dictionary`,
`Brain.clear_goals(kind)`. Intents: `{"kind": "move", "goal": ..., "activity": "following you"}`.
**Tests:** `test_follower_keeps_within_two_tiles`, `test_stay_order_holds_position`,
`test_follower_attacks_what_attacks_the_leader`, `test_given_spear_is_wielded_if_better`,
`test_followers_cross_edges_and_the_sound_with_the_hero`.

### Task 6: Conversations and quests
**Files:** create `rules/world/conversation_def.gd`, `rules/world/quest_def.gd`, `rules/world/talk.gd`,
`rules/world/parts/conversation.gd` (registered as `Conversation`, holds the conversation id),
`rules/world/parts/secret.gd` (registered as `Secret`), `content/conversations/`, `content/quests/`;
modify `rules/content/content_db.gd` (load and validate both), `rules/hero/hero.gd` (`quests`,
`flags`); test `test/rules/talk_test.gd`.
**Interfaces:** `Talk.open(world, npc_id) -> Dictionary` (`{ok, reason, text, choices: [{id, text,
enabled, why}]}`); `Talk.choose(world, npc_id, choice_id) -> Dictionary`, the next node or
`{closed: true}`; `Hero.quest_state(quest_id) -> Dictionary`; `QuestDef` has `id`, `name`, `steps`
(PackedStringArray) and `xp`. Validation rejects unknown node, quest, item, condition and action ids.
**Tests:** `test_base_choices_added_to_every_talker`, `test_cannot_talk_to_hostile_or_distant`,
`test_quest_finishes_by_any_route_and_pays_once`, `test_unknown_ids_fail_validation`,
`test_secret_pays_once_and_notes_journal`, `test_dead_follower_and_trader_are_cleaned_up`.

### Task 7: Trade and aetherium
**Files:** create `rules/world/trade.gd`, `rules/world/parts/stack.gd` (`Stack`),
`rules/world/parts/commerce.gd` (`Commerce`), and `content/blueprints/aetherium.tres`, `spear.tres`,
`bread.tres`, `rope.tres`, `sling_stone.tres`; modify `rules/world/talk.gd` (trade choices);
test `test/rules/trade_test.gd`.
**Interfaces:** `Trade.buy_price(zone, trader, item) -> Dictionary` (`{price, why}`),
`Trade.sell_price(...)`, `Trade.buy(world, trader_id, item_id) -> Dictionary`, `Trade.sell(...)`,
`Trade.give(world, npc_id, item_id) -> Dictionary`. Aetherium merges into one stack per carrier.
**Tests:** `test_prices_follow_feeling_and_explain_why`, `test_buying_moves_item_and_aetherium`,
`test_trade_refusals_and_unwield_on_give`, `test_aetherium_merges_into_one_stack`.

### Task 8: The places and the introduction
**Files:** modify `rules/world/zones.gd` (layouts `ballycastle_harbour`, `ballycastle_seafront`,
`brockley` and a 32×20 `east_light`; edges opened on Church Bay; `platform` retired; people and
schedules); create blueprints `stone_warden`, `heart_stone`, `axe_mark` (secret) and `currach`,
conversations for Maren, Siobhán, Cathal and Niamh, and the quest `light_over_rathlin`; modify
`game/iso/pixel_sprites.gd` (sprites for the new people and things); test `test/rules/places_test.gd`.
**Tests:** `test_every_zone_builds_and_validates`, `test_harbour_start_shows_the_light_and_starts_the_quest`,
`test_claiming_the_heart_finishes_the_introduction`, `test_beasts_will_not_enter_the_heart`,
`test_siobhan_sells_a_spear`, `test_maren_follows_once_freed`.

### Task 9: The iso view: crossing, talking, trading and the map
**Files:** modify `game/iso/iso_zone_view.gd` (reads `World`, edge clicks, talk panel, world-map panel,
wield key, follower and reputation lines on hover, dev actions `talk:id`, `choose:n`, `travel:zone`,
`row`), `scenes/iso_zone.tscn` if needed; test `test/game/iso_view_test.gd`.
**Tests:** `test_clicking_beyond_an_edge_crosses`, `test_talk_panel_lists_numbered_choices`,
`test_map_panel_lists_known_places_with_turns`, `test_hover_lists_feeling_reasons_and_prices`.

### Task 10: The gate run, evidence and docs
**Files:** create `test/rules/q4_gate_test.gd`; update `docs/STATE.md`, `docs/decisions.md`,
`docs/design/milestones.md`, `docs/evidence/q4/` (captures and notes) and `docs/plans/q4-scope-report.md`.
**Test:** `test_q4_gate_run`, which plays one scripted run: escape the harbour with Maren, row
across, strike Cathal and watch the islanders' feeling shift, buy a spear from Siobhán and give it to
Maren, who wields it, kill an NPC and see them remembered in another zone after save and load, claim
the heart. It checks every promise in the Q4 gate.
**Then:** run the full suite, capture the clips, get one whole-branch review (verify-implementation),
fix its Critical and Important findings test-first, write the scope report, and open the PR.
