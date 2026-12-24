# Caves of Qud parity ledger

Ruairi (2026-12-20 11:19): the game starts out as a clone of Caves of Qud. It differs only in its
world, its view, some extra features and the project's other stated goals. When deciding whether to
add a Qud feature, tell Ruairi. This file tracks every Qud system and where it stands. Update it in the
same PR as any change to one of these systems.

Status: **In** (built and tested), **Partly** (what is missing is named), **Not yet** (the planned
milestone is given), **Different on purpose** (the reason and who decided are given). Anything
not marked Different on purpose is meant to end up working like Qud. Source for Qud's
behaviour: docs/research/caves-of-qud-deep-dive.md.

## World and time
| Qud system | Status | Notes |
| --- | --- | --- |
| Zones linked by edges, world map travel, no travel with a hostile in view | In (Q4) | Zones are 32x20, not Qud's 80x25. |
| Zone persistence, freezing, catch-up on return | In (Q4) | Catch-up follows schedules. |
| Travel time by terrain | In (Q5) | Each place has a terrain: road 20, grass 30, moor 40, cliff 60 turns. A trip adds up each place passed into, and the map says how. |
| Getting lost on the world map | Different on purpose | Out of scope (Ruairi 2026-12-20 17:29): world-map travel always arrives. Now a CLAUDE.md non-goal. |
| Depth and strata (caves under zones) | Not yet | Unplanned. Candidates: Bruce's Cave, sea caves. |
| Procedurally generated zones, villages and quests | Different on purpose | Hand-built zones (CLAUDE.md non-goal, Ruairi 2026-12-20). |
| Generated histories and names (sultans, relics, places) | In (histories milestone), different on purpose | Ruairi (2026-12-24 17:34, 17:36): a sophisticated, sensible generated past not tied to Rathlin, no hand-written names; only the history is generated, maps stay. [diff] Qud writes five sultans from random events with causes invented after; here a Dwarf Fortress-style simulation of 3 peoples, about 12 sites and their notable figures over 400 years needs a cause first (rules/history/history_sim.gd). Names come from generated naming languages (Martin O'Leary's method) with meanings. Each event has a plain chronicle and a carving in the winners' voice (Qud's gospel and tomb inscription). Found on 5 carved standing stones (each its own people's boasts, most notable first; one carving a stone, as each Qud engraving holds one gospel), one relic a game (Qud has several), and the salt rite (Cathal, Niamh, 3 stories each); all are secrets; the journal (J) sorts them by year. Not yet: generated villages, shrines to pray at, relic standing with factions, books. |
| Energy timeline: quickness, move speed, action costs | In (Q3) | No ±10% jitter; fixed tie-break; the order of who acts next is shown. |
| Day and night clock | In (Q6) | Clock, schedules and darkness (see Light radius and darkness). |

## Combat and body
| Qud system | Status | Notes |
| --- | --- | --- |
| To-hit roll against DV | Different on purpose | No dice (pillar 3, Ruairi). Dodging is done by moving out of a shown attack. |
| Penetration against AV | In (Q3) | A deterministic count of penetrations. |
| Shown enemy intent | Different on purpose | An addition (pillar 3). |
| Critical hits, weapon-class riders (bleed, daze, cleave) | In (Q5) | A crit happens when the target is unaware of you (not hunting you) or flanked, and adds +1 PV. Riders: blade bleeds (3 turns), axe cleaves armour (-1 AV), cudgel dazes (the next action takes twice as long, never a lost turn), spear and long blade pierce (+1 PV more). Hover shows the crit before you strike. [diff] Qud crits on a natural 20. Prone and stuck crits wait for Q6 statuses. |
| Missile weapons (bows, slings) with an exact path | In (Q5) | Sling (sling stones, range 8) and short bow (arrows, range 10). Wield, reload (a move), fire: the first creature or wall on the exact line is hit, shown before you loose; penetration and crits as in melee; the ammunition lies where it struck; the shot makes a noise there. Beasts tagged ranged keep their throws. |
| Throw anything | In (Q3) | |
| Single HP pool | Different on purpose | Wounds per body part with a critical condition (Ruairi). |
| Anatomy with body parts and slots | In (Q6) | Per-part wounds, armour and severing. Body parts hold Qud's slots (head, face, body, back, arms, hands, feet), one item each; wear and take off cost an action; a lost limb drops what it wore. [diff] Worn armour guards the parts it covers (a jacket: torso and arms) because our wounds are per part; Qud averages AV over a shared pool. |
| Dismemberment and severed parts | In (Q5) | An axe crit that brings a limb (never the head or torso) to 0 takes it off: it drops as an item ("Cathal's left arm"), what that hand held falls, a lost leg doubles move time, no arms means nothing can be wielded. Hover warns when a blow would sever. [diff] Qud rolls for dismemberment. |
| Regrowing limbs | Not yet | Planned through cultivation (Q8). |
| Permadeath | Partly | The hero can die; the bloodline carrying on is reserved for later. |

## Character and growth
| Qud system | Status | Notes |
| --- | --- | --- |
| Genotype, calling and caste | Different on purpose | Origins, Aspects and archetypes (Ruairi's progression brief). |
| Starting equipment by calling or caste | In (Q6) | Each archetype has Qud's "Equipped" and "In inventory" lists (Ruairi 17:29): Breaker a cudgel, buckler and padded jacket, and a whetstone; Wildcaller a short bow, oilskin cloak, 12 arrows and a bone whistle (the planned snare was cut: traps are Not yet); Artificer a hatchet and leather apron, a toolkit, lamp oil and 2 scrap iron. Everyone also carries a torch and a waterskin. Creation's summary lists the kit. Later classes will add their own. |
| Point-buy attributes | In (Q5) | Five attributes (S, D, C, E, R); 5 points at creation, each attribute from 2 to 8 (lowering one gives its point back). The creation screen walks Qud's order: origin, archetype, body and traits, attributes, name, summary. |
| XP from kills by level gap, quests, first visits, secrets | In (Q3-Q4) | Ruairi chose Qud's mix (03:14). |
| Mutations, mutation points, random offers, defects | Different on purpose | Deed-earned powers at milestone levels (Ruairi's brief); Q7. |
| Classes earned by deeds at level 5 | In (Q8.1), different on purpose | [diff] Qud has no classes: a calling or caste at creation, then skill and mutation points each level. CLAUDE.md names LitRPG growth as a difference. At level 5 the System offers two classes per archetype: a baseline, and one earned from the hero's path, which fills from world deeds by content rules (rules/progression/path_feed.gd, content/path). Each class has one grid action and one passive (rules/world/class_powers.gd). Root and Flurry use Qud's idea of a per-target wait rather than once a fight, since the grid has no fight boundary. Not yet: Hidebound (needs befriending beasts), a second class action, cultivation (Q8.2), specialisation and evolution (Q8.3). |
| Skill trees bought with points, faction trainers | Partly | Ruairi (11:27): skills grow by use and trainers can teach a rank (Cathal throwing, Maren mechanics, Niamh first aid) for rite balance. Each taught rank records its source, so the System can grant skills later, as in Path of Dragons. Skill trees (prerequisites, techniques) are not built yet. |
| Cybernetics | Different on purpose | Technology fails (Ruairi). It could come back as System-bonded runes. **Ask Ruairi** when Q8 is planned. |
| Glimmer (psychic power draws hunters) | Not yet | Unplanned. |

## People and society
| Qud system | Status | Notes |
| --- | --- | --- |
| Brain, goal stack, AI parts | In (Q5) | Goals: kill, hunt (where it last saw you, 5 turns), flee, investigate a noise, follow, stay, guard, wander (deterministic). The top goal's next step is the shown intent. Qud's add-on AI parts (flocking, keeping distance) are not built yet. |
| Faction and demeanor hostility | In (Q4) | |
| Reputation with factions | In (Q4) | Covers islanders and mainlanders. |
| Personal opinions with reasons and duration | In (Q4) | Last 7 days. |
| Conversations with predicates and actions, base conversation | In (Q4) | |
| Followers: ask, command, equip them from gifts | In (Q4) | Only when the player asks (Ruairi). Commands are follow, stay and go home. Since Q5 a follow order outlasts the leader leaving the zone. |
| Water ritual | In (Q5) | The salt rite: the first rite with a named person who doesn't dislike you gives +100 standing (+50 if they are wary) and a rite balance (50, up to 150). Earn it by sharing a secret (+50) or true gossip (+100); spend it on their secret (-50), their training (-50) or their company (-100). Killing someone you shared it with makes you an oathbreaker (-150 with every faction). [diff] Salt and water, not water alone. |
| Proselytize, beguile, other ways to gain followers | Not yet | Unplanned. |
| Trade with physical currency, prices from reputation and Ego | In (Q5) | Aetherium is a stack (Ruairi). Presence = Ethera (our Ego) plus standing bands (liked +1, loved +3, disliked -1, hated -3); multiplier 0.20 + 0.04 x presence, 5% to 95%; buy = value / multiplier, sell = value x multiplier. Feeling only decides whether they trade (not when hostile or hating). Merchants restock their starting goods each dawn (06:00). Qud's base is 0.35 at an ordinary Ego; ours is 0.36 at a starting Ethera of 4. |
| Secrets as tradeable journal entries | In (Q5) | Secrets are bought and shared in the salt rite, once per person; learning one pays 25 XP once. Gossip is made from the deaths the world remembers, so it is true. |
| Quests pay once, by any route; optional main quest | In (Q4) | Only the introduction is guided (Ruairi). |
| Hostiles following you across zone edges | In (Q6) | A creature hunting you that stands next to you when you walk off an edge comes with you, arrives beside you and acts after you (Qud: monsters that are very close follow). Never into the boat or onto the world map (still barred with a hostile in sight). Pointing past the edge warns "Rail hound is next to you and will follow." Followers busy fighting now cross too. |

## Items and the physical world
| Qud system | Status | Notes |
| --- | --- | --- |
| Liquids: pools, pour, fill, coat, mix | In (Q6), small set | Water, seawater, lamp oil and blood, in drams (Qud). A tile holds 100; more spills north, east, south, west, then runs off. Sea and water tiles are endless seawater. Pour (P) and fill (G) cost an action; a thrown flask breaks and spills (a waterskin doesn't). Standing in a pool coats you wet, oily or bloody for 10 turns after you leave; water rinses oil off. Bleeding leaves 4 drams of blood a turn. A pool's properties come from whatever makes up a third of it. Waterskin 64 drams, flask 32. [diff] No fluidity spread over time, no wading depth, no mixing names. |
| Temperature and fire | In (Q6) | Qud's model: 25 at rest, flame points (lamp oil 250, cloth and wood 300, flesh 400, stone never), cooling toward 25 by the larger of a fiftieth of the difference and 5. A lit torch applied (T, then click beside you) or thrown adds 400. Burning pools heat what stands in them and flammable neighbours by 150 a turn and use 4 drams. Burning creatures take 1 + degrees over / 200 to the torso, and 1 to each leg in fire. Oily x1.5 heat, wet x0.5, water puts you out. Burns are credited to whoever lit the fire. [diff] Fire spreads only through flammable pools and creatures, never terrain or items (Q6); no cold or freezing yet. |
| Electricity and conduction | Different on purpose (Q6) | Electricity barely works since the System arrived, so the only source is a storm glass (a System relic: one charge, fills at dawn, range 6, in sight; Z). A dry tile takes 5; a conductive one (water, the sea, a wet creature) carries the bolt through every joined conductive tile up to 12 steps and hits everyone there for 4, the user too. The preview names everyone it would hit. [diff] Qud's arcs come from charge and jump at random; here they are fixed and shown. |
| Gas | Not yet | Unplanned; it would need deterministic spread. |
| Light radius and darkness | In (Q6) | Day 06:00-20:59, dusk to 21:59, night to 05:59. Outside light nobody sees past 4 tiles at dusk or 2 at night; Night-eyed +2, Night-blind -1 (the hero's traits). A lit torch (an action to light, 300 turns) lights 4 tiles in its line of sight, carried or lying down (Qud's torch radius). The view dims and shades what you can't make out. |
| Walls that break (digging) | In (Q6) | Stone walls AV 6, 30 HP; field walls AV 2, 8 HP. A blow (X, then click the wall) uses the penetration rule; axes and picks add 2 PV. A blow that can't penetrate is refused (no turn lost). Broken walls become rubble; blows are heard; damage is saved. [diff] Qud walls take any damage and you can dig with any weapon by auto-attacking; here the blow count is shown on hover. |
| Containers, weight, carry limit | In (Q6) | Capacity is Qud's 15 x Strength (Pack mule +15); held and worn things count, and a stack weighs as one thing. Over it you can't move but can still act and drop (D). Chests hold things; take and put cost an action. Taking from an owned chest while the owner sees you is theft: their opinion -25 and -50 standing with their people, without making them hostile. Only the hero has a limit for now. |
| Stealth and noticing | Different on purpose (Q6) | Qud has no player stealth; Ruairi wants sneaking (17:29), so it borrows Cataclysm's without dice. A creature notices you within its sight, capped by the light on your tile (Q6 light), and in its line of sight. Sneaking (C, free to toggle) cuts that by 2 (Loud: 1), never below 1, and each step takes twice as long. Attacks, shots and thrown noise still give you away. Hover: "Notices you within 6 tiles (4 while you sneak)" and "It hasn't noticed you." At night the view hides creatures you can't make out. The bone whistle (B) puts a sound up to 6 tiles away. Unaware blows still crit (Q5). |
| Hidden things and searching | In (Q5), different on purpose | No roll: a hidden thing is found when you stand next to it and Dexterity + Ethera reaches its difficulty, or by Search (S, one turn, +2), or by learning the secret that names it. Hover beside one says "You sense something here." Qud rolls Intelligence. Siobhán's Boathouse cache (11) and a seafront cellar hatch (8). |
| Artifact identification | Not yet | Unplanned; it would need to be roll-free. |
| Tinkering: disassembly, recipes, mods | In (Q6), deterministic | Take apart (fixed yield per item; a toolkit adds 1 of the first material). Recipes (RecipeDef in content/recipes) come from the archetype kit or the salt rite (Cathal teaches the torch for 50). Mods: at most 3 per item, each once; sharp (+1 PV, scrap iron; blades, axes, spears; a whetstone lets anyone apply it), reinforced (+1 AV, leather; armour). Materials stack: scrap iron, timber, cloth, leather, System shard. [diff] Qud rolls for extra bits and a 25% chance to learn a recipe; data disks and bits tiers are not in. |
| Traps and snares | Not yet | Cut from the Wildcaller kit in Q6 rather than ship an item with no rule (the no-placeholders rule). |
| Cooking and meal effects | Not yet | Unplanned. |
| Hunger and thirst | Different on purpose | Not now (CLAUDE.md non-goal, Ruairi 2026-12-20); possibly later. |
| Water as currency | Different on purpose | Aetherium (Ruairi 10:05). |

## The hub (Q7)
Qud has no base building: its villages are found, not made. The hub is an addition Ruairi asked for
(Loop Hero's camp and city builders, 2026-12-20 02:27), built on Qud's parts and rules.
| Qud system | Status | Notes |
| --- | --- | --- |
| Building on tiles | Different on purpose (Q7, reworked 2026-12-24) | K opens the build panel in a zone whose heart you claimed. Five buildings to scale (Ruairi 2026-12-24): a 4x4 shelter with two bunks, a 2x2 stockpile (crate and log stack), a 3x2 workbench and forge lean-to, and a 4x3 infirmary with two cots. Their footprints are content (`#` timber wall, `+` doorway, `.` floor, letters for the furniture); pointing shows the whole footprint green or red, R turns it. Every tile must be open floor; the infirmary must stand wholly in the heart's glow (4 tiles), the forge wholly outside it. Timber walls block movement and sight and can be broken. Your pack and your stockpiles pay. Striking any tile of your building takes it down, gives half back and restores the ground. |
| Healing over time and resting | In (Q7, reworked 2026-12-24) | Qud's regeneration (Ruairi 2026-12-24): every body heals (20 + 2 x (Con - 4 + Reg - 4)) hundredths of a point a turn, at least 5, into its most hurt part that is not bleeding, paused for 5 turns after being hurt and while anything hostile is in sight. Ctrl+Space sleeps anywhere, as Qud's rest: until healed, or until dawn when nothing needs healing, at most a day; you wake if hurt or if something hostile comes into sight, and can't fall asleep with one in sight, while burning, or unhurt in the morning. [diff] A crippled part comes back slowly, about a day of calm at the base rate (Ruairi's card, 2026-12-24), at 1 point with a scar; within 2 steps of an infirmary you heal twice as fast. NPCs regenerate at the base rate. |
| Crafting stations | In (Q7, reworked 2026-12-24) | Tinker anywhere, as in Qud (Ruairi's card, 2026-12-24): recipes need only knowing them and the materials. Buildings unlock jobs instead: a worked workbench makes a torch and a worked forge 6 arrows each dawn from a stockpile. |
| Salvage for building | In (Q7) | Driftwood, broken fences, a stove-in boat, fallen masts, a tumbled byre and a rusted gate lie on the island: 19 timber, 6 cloth, 4 scrap iron and 1 leather in all, exactly enough for every building and both jobs' first dawn. Standing beside one, the pack (I) offers to take it apart, as Qud's disassembly gives bits. |
| Followers living and working at the hub | Different on purpose (Q7) | Qud followers only travel and fight. Here an islander you ask can move into a free bunk and work one building within 6 steps of it; their schedule moves to the hub. Asked to come along, or if their shelter comes down, they follow you again. Work reach is counted to the building's nearest tile. A workbench worker makes a torch and a forge worker 6 arrows each dawn from a stockpile; an infirmary worker mends crippled parts within 2 steps, without a scar. |
| Cultivation at the place of power | Not yet (Q8) | The heart's glow does nothing yet but bound where buildings stand. |
| Hub tiers, lookout, jetty, raids | Not yet | Raids are a possible future goal (Ruairi 2026-12-20). |

## Engine and presentation
| Qud system | Status | Notes |
| --- | --- | --- |
| GameObject, Parts, Blueprints, Events | In (Q3) | |
| Keyboard movement and waiting | Partly (Q6) | Arrow keys and the number pad step in screen directions (Up is up the screen); Space waits a turn; Shift+Space waits up to an hour and stops when a hostile is in sight, you are hurt or anything happens. [diff] Qud's numpad is grid-aligned; here the grid is turned 45 degrees on screen. Not yet: auto-explore and travel to a clicked tile. |
| Saves | In | A folder holding hero.json and world.json. A real Q4 save (test/fixtures/q4_save) loads and plays on in Q5, and a Q5 save in Q6. F5 saves, F9 loads, closing the window saves (as Qud saves on quit), and the first screen offers "Continue your saved survivor". |
| Wander mode, Roleplay mode | Not yet | Unplanned. |
| ASCII tiles, look mode | Different on purpose | HD-2D isometric view with hover explanations (Ruairi). |
| Steep start | Different on purpose | A gentle first hour (pillar 5). |
