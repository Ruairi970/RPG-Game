# Decisions

| Date | Decision | Reason | Evidence |
| --- | --- | --- | --- |
| 2026-12-19 | Turn-based combat in 2D side view, Darkest Dungeon style | Ruairi's call | Pre-production doc |
| 2026-12-19 | The hero can die; the bloodline passes to heirs (heir UI postponed) | Ruairi's call | Pre-production doc |
| 2026-12-19 | Character design draws on Caves of Qud and Cataclysm: DDA (body parts, mutations, traits, learn-by-use) | Ruairi's call | Pre-production doc |
| 2026-12-19 | Engine: Godot, typed GDScript | Ruairi's call | Thread message |
| 2026-12-19 | Pin Godot 4.7.1-stable and GdUnit4 v6.2.3 | Newest pair GdUnit4 lists as compatible | docs/research-log.md |
| 2026-12-19 | Combat line: 8 slots x 2 depths shared by hero, enemies and props | Gives a solo hero space in side view | docs/design/combat.md |
| 2026-12-19 | Attacks hit whatever occupies the targeted slot when the intent resolves | Makes luring, baiting and intercepting real rules | docs/design/combat.md |
| 2026-12-19 | Moving and guarding are quiet; strikes and thrown noise are loud | Otherwise every step re-aims sound hunters at the hero and protection becomes impossible | test/rules/combat_rules_test.gd |
| 2026-12-19 | Evolution powers implemented as rules actions gated by granted_actions | A power must be a new verb, testable headless | test/rules/earned_powers_test.gd |
| 2026-12-19 | The graybox UI is built in code, not hand-edited .tscn | Scene files are fragile for agents to edit | game/graybox_view.gd |
| 2026-12-19 | Reaching slot 8 ends a fight as "passed" (slip through) | M2 fights could only end by retreat; the M3 third route needs a non-violent way past | test/game/campaign_test.gd |
| 2026-12-19 | Breaking away costs +3 Resonance and the last pack item, and returns you to the previous room | Retreat must cost something but never kill | rules/expedition/expedition.gd |
| 2026-12-19 | Only the powered plot's structure affects the field; others are built but idle | "Home is a decision": power is the scarce choice, moving is free | rules/settlement/settlement.gd |
| 2026-12-19 | Signal Loft's speaker is triggered from the Signal Box room | Makes the Loft route a real detour, not a free button | test/game/campaign_test.gd |
| 2026-12-19 | Saves only at home; each expedition pays out once, tracked by id | Blocks reload farming and duplicate payouts | test/game/campaign_test.gd |
| 2026-12-19 | Trackers re-aim when the hero moves, and switch to the torso once the aimed limb is crippled, at planning time | Telegraph must show exactly what will happen; limb-only damage could never kill | test/game/campaign_test.gd |
| 2026-12-19 | Save format v2 (hero, settlement, district, campaign); v1 hero saves migrate to a fresh depot | Keep M2 saves loadable | test/game/campaign_test.gd |
| 2026-12-19 | Combat reworked Darkest Dungeon style: two sides of 4 ranks, speed order, 1 action a round, rank-limited strikes, bleed, Death's Door, ranks close up; still no hit rolls and every attack telegraphed | Ruairi: "gameplay and combat should also be like Darkest Dungeon" | test/rules/combat_rules_test.gd |
| 2026-12-19 | Slip-through removed; the third route fights through | Darkest Dungeon has no passing; fights are now winnable | test/game/campaign_test.gd |
| 2026-12-19 | Darkest Dungeon inventory: 8 stacked slots, provisions bought with salvage, unused provisions lost on return, loot left on the floor when full | Ruairi: inventory more like Darkest Dungeon | test/game/campaign_test.gd |
| 2026-12-19 | Light meter, curios that react to provisions, Resonance 8+ adds enemy damage, static tonic | Darkest Dungeon gameplay, single hero | docs/design/loop.md |
| 2026-12-19 | Offers no longer open each homecoming; levels from experience, Skill Selections only at milestone levels 3 and 6, level 10 evolution reserved | Ruairi: Path of Dragons-style milestones | docs/design/growth.md |
| 2026-12-19 | One main character stays; party rosters stay a non-goal | Ruairi's answer on the decision card | Thread message |
| 2026-12-19 | Tone: the hero is not a chosen saviour; everyone got the same System and potential | Ruairi's direction | CLAUDE.md |
| 2026-12-19 | M4 creator: 4 origins, 3 bodies, 10 traits (not 12), 3 bloodlines; vows, appearance and the practice dummy deferred | Smallest creator that changes play; each option is a rule, not a stat | test/game/growth_m4_test.gd |
| 2026-12-19 | Bloodline awakening is chosen by conduct at 3 line points, not picked from a menu | Fork by deeds; line points from innate use and high-Resonance homecomings | docs/design/bloodlines.md |
| 2026-12-19 | Skills by use: 4 skills, ranks at 3/8/15 uses, max 3 uses per fight, rank 2 unlocks a technique | Learn-by-use without farming | test/game/growth_m4_test.gd |
| 2026-12-19 | On death, the next survivor keeps the bloodline id (heir UI still postponed) | Reserve the lineage data now | game/campaign.gd |
| 2026-12-20 | Growth follows Ruairi's progression brief: aspects, archetypes, five attributes, deed journal, classes earned at a level 5 gate, cultivation, specialisation 9, evolution 12; Skill Selections at 3 and 6 retired | Ruairi: "adapt the development cycle to pivot in the direction it points to" | test/rules/progression_test.gd |
| 2026-12-20 | At the class gate XP is kept, not lost, and levels apply once a class is chosen | Delaying the choice should not cost progress | test/rules/progression_test.gd |
| 2026-12-20 | Raising a maximum (level, form) never heals; hp is only clamped down | Brief's modifier-stability rule; blocks free healing from form switching | test/rules/progression_test.gd |
| 2026-12-20 | Gameplay pivots toward Caves of Qud and Cataclysm; world stays Earth with a hub you grow; Darkest Dungeon and Tidelands combat rejected; view pending Ruairi's choice | Ruairi's answer on the decision card | Thread message |
| 2026-12-20 | View: isometric 2.5D with an HD-2D feel (Octopath-like, less cartoony), using Godot's built-in 3D, Sprite3D, glow and DOF; no add-on | Ruairi's answer on the view card | docs/design/art-direction.md |
| 2026-12-20 | Grid fights: speed timeline (400 / speed ticks), shown intents; melee lands only if still adjacent, ranged hits locked tiles, moves re-plan when the hero acts | Deterministic and readable, Qud/Cataclysm structure without dice | test/rules/tactics_test.gd |
| 2026-12-20 | Hand-built sites from text layouts; no procedural maps yet; hunger and thirst left out until Ruairi says otherwise | Existing non-goals; lower barrier to entry | docs/design/tactics.md |
| 2026-12-20 | The hub is an island close to the mainland; outings cross to mainland sites | Ruairi, as in Path of Dragons | docs/design/hub.md |
| 2026-12-20 | No hunger or thirst for now; keep it possible to add later | Ruairi | CLAUDE.md |
| 2026-12-20 | The isometric fight is the main scene; the old side-view graybox stays at scenes/main.tscn | The pivot's build is what Ruairi should open first | project.godot |
| 2026-12-20 | Walls nearest the camera are cut low (cutaway) so no tile is hidden | Readability pillar; standard isometric practice | docs/evidence/q2/platform_start.png |
| 2026-12-20 | Vendor 16 gamedev-claude-plugins (MIT, pinned fa5e042) into .claude/agents and .claude/commands with plugin-prefixed names; a planning loop runs every milestone | Ruairi asked to use the plugins for a more sophisticated, well-planned workflow; threads load repo .claude/ but not marketplaces | docs/design/plugins.md |
| 2026-12-20 | Q3: the island is a grid zone like any other; the world is Qud-style linked zones with a world map, made more approachable | Ruairi 02:27 | docs/superpowers/specs/2026-12-20-island-hub-design.md |
| 2026-12-20 | Q3 base building follows Loop Hero's camp and city builders: placed buildings with footprints, tiers that unlock, survivor workers, the glow limits placement | Ruairi 02:27; no percentage bonuses per CLAUDE.md | same spec, 5.4-5.5 |
| 2026-12-20 | No raids and no tides in Q3 (raids a possible future goal) | Ruairi 02:27 (raids); tides added little without raids (my call) | same spec, section 2 |
| 2026-12-20 | The island is Rathlin, off Ballycastle; every character is invented | Ruairi 02:35 | docs/superpowers/specs/2026-12-20-island-hub-design.md |
| 2026-12-20 | Remove the bell garden and the Darkest Dungeon leftovers, including the retired side-view build | Ruairi 02:35 | same spec, section 10 |
| 2026-12-20 | Survivors are full NPCs (schedules, talk, trade, can die); one seamless Qud/Cataclysm-style simulation, no modes | Ruairi 02:35 | same spec, sections 5-6 |
| 2026-12-20 | Tone: System-made medieval fantasy over modern Earth, not a zombie apocalypse | Ruairi 02:38 | same spec, section 2 |
| 2026-12-20 | Proposed: split Q3 into the world's bones (Q3) and the hub building (Q4); later milestones shift by one | Keeps each milestone buildable; awaiting Ruairi | same spec, section 9 |
| 2026-12-20 | Removed the side-view build (M1-M4 encounters, expedition, settlement, evolution offers, scenarios, graybox) and its tests; kept body rules (rules/body), deed log (rules/progression), creator, bloodlines, skills; ported their tests | Ruairi 02:35: drop the Darkest Dungeon leftovers; the build was retired | test/rules/creation_test.gd, test/rules/save_test.gd |
| 2026-12-20 | Bell garden replaced by Rathlin's East Lighthouse yard (seal bull, foghorn); Death's Door renamed critical condition | Ruairi 02:35 | docs/evidence/q2/east_light_lure.png |
| 2026-12-20 | Bloodline awakenings read the journal (lured, ally_protected, moulted, retreated) instead of the removed evidence ledger | The ledger belonged to the side-view build | test/rules/creation_test.gd |
| 2026-12-20 | Combustion, electricity and explosions barely work since the System; magic and classes carry people | Ruairi 02:54 | docs/superpowers/specs/2026-12-20-qud-bones-design.md |
| 2026-12-20 | Islanders follow only when asked; party combat not a focus | Ruairi 02:54 | same |
| 2026-12-20 | Functionally very close to Caves of Qud; optional story, no planned fights after the introduction, no railroading; art stays HD-2D, not Qud's | Ruairi 02:54, 02:56 | same; docs/research/caves-of-qud-deep-dive.md |
| 2026-12-20 | Proposed: rebuild the rules core on Qud's entity, part, blueprint and event model (Bones 1) before the hub; milestones Q3-Q8 reordered | Qud's own architecture; port before adding; awaiting Ruairi | same, sections 5-6 |
| 2026-12-20 | Experience follows Qud's mix: creatures by level gap (nothing far below you), quests, first visits, secrets; 100 XP a level, cap 12 | Ruairi chose "Approve, with Qud's mix" 03:14 | docs/superpowers/specs/2026-12-20-qud-bones-design.md section 4 |
| 2026-12-20 | Q3 Bones 1 built natively in this session (no subagent per task), with one verify-implementation agent at the end | CLAUDE.md allows at most 4 agent consults per milestone; 2 used | docs/plans/q3-bones-1.md |
| 2026-12-20 | Zone timeline: quickness = 25 x the Q1 speed (speed 4 gives 100); a step costs 100000 / move speed, times terrain, times 2 with a crippled leg or flipper; "%" deep water blocks movement, not sight | Keeps Q1 tempo on Qud's energy numbers | test/rules/zone_test.gd |
| 2026-12-20 | Q3 Bones 1 built: Entity/Part/Blueprint/Event core, Zone timeline and clock, brains and factions, penetration against per-part armour, throw anything, System powers as a part, schedules and fleeing, Church Bay with Cathal and a ram, Qud XP mix; the Q1 TacticsFight, TacticsActor and Sites are deleted and the iso view reads a Zone (scenes/iso_zone.tscn) | Approved plan docs/plans/q3-bones-1.md; every Q1 test ported first | test/rules/zone_*_test.gd, church_bay_test.gd, docs/evidence/q3 |
| 2026-12-20 | Creatures notice others within 8 tiles (plus line of sight); a creature fights whoever it is hostile to, and one tagged "flees" (islanders) runs home from whoever is hostile to it | Without a sight radius the ram sees the whole bay at once; islanders are not hostile to beasts | test/rules/church_bay_test.gd |
| 2026-12-20 | An attack is shown for one hero turn before it can land; striking someone not hostile needs a second click; throws preview their landing tile; the game saves the hero with their zone (F5/F9, "world" section, same save version); the ram has a daily round to the harbour green | Independent verify-implementation check (3rd of 4 consults): unseen hits broke pillar 3; the playable test needs a beast that comes and a save in play | .superpowers ledger (local), test/rules/zone_combat_test.gd, test/game/iso_view_test.gd, test/rules/save_test.gd |
| 2026-12-20 | The place of power is Brockley, the Neolithic stone-axe site on Rathlin | Ruairi chose it on the decision card (10:02); open ground to build on and a history of human work | docs/design/hub.md |
| 2026-12-20 | The currency is called aetherium (a spin on the Path of Dragons name, so it is not mistaken for the real cryptocurrency) | Ruairi, 10:00-10:05 | docs/design/hub.md |
