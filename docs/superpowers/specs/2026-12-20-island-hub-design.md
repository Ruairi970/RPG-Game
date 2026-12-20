# Q3 design: one seamless world, and Rathlin (revision 3)

Status: revision 3, superseded as the Q3 plan by docs/superpowers/specs/2026-12-20-qud-bones-design.md (revision 4).
Kept for the Rathlin setting, the tone (section 2) and the later hub milestone. Nothing here is built yet.

Ruairi's direction, in his words:
- 02:27 "The island as a grid map just like anywhere else in the world, again take inspiration from
  caves of Qud for world design, but improve the visual direction and approachability. As for the base
  building, take inspiration from the hub world of loop hero and from city builder/management games.
  Regular raids are not necessary at the moment, but may be a goal in the future"
- 02:35 "Remove the idea of a bell garden, as it doesn't make sense, and any of the deprecated macabre
  themes left over from the initial darkest dungeon style prompt. The island can be rathlin off the
  coast of Ireland. Survivors are NPCs that live lives and can die and be interacted with just as any
  other character or enemy can. Again, base the bones of the game and a lot of the underlying mechanics
  and interactions of Caves of Qud and cataclysm, with interconnectivity and seamlessness as the goal"
- 02:38 "while the game is set in post apocalyptic earth, use inspiration from path of dragons and
  similar LITrpgs and make the world more medieval fantasy themed due to the system apocalypse than a
  the walking dead style apocalypse"

Revisions 1 and 2 are superseded. They had tides, raids, menu-like survivors and fights as separate
scenes. The planning passes behind revision 1 are in docs/plans/q3-island-hub-passes.md, and section
12 says what still holds from them.

## 1. Intent

The bones of the game are Caves of Qud and Cataclysm: one simulated world where the same rules apply
everywhere and things connect. There is no separate fight mode, hub mode or menu world.

You, the people of Rathlin and the creatures the System made are the same kind of thing. Each is a
body on a tile, with parts that can be hurt, acting on one shared clock. Items are objects that lie
on tiles; you can carry them, drop them or throw them. Places are zones you walk between.

The island hub is a real place that you build up: a Loop Hero camp on a city-builder map. The people
who live there live their own lives in it.

Beyond Qud and Cataclysm we add the HD-2D look (docs/design/art-direction.md) and a first hour that a
newcomer can play without a wiki (pillar 5).

The place is Rathlin Island, off Ballycastle on the north coast of County Antrim (Ruairi, 02:35).
Real facts the map uses (Wikipedia, "Rathlin Island", read 2026-12-20):
- Reverse-L shaped, about 6 km east to west and 4 km north to south.
- Cliffs up to 70 m; the highest point is Slieveard at 134 m.
- About 140 residents (2021 census). Church Bay is the harbour and main settlement.
- A ferry crosses about 11 km of sea to Ballycastle.
- Seabird cliffs in the north, the East Lighthouse, Bruce's Cave, and the Neolithic stone-axe working
  site at Brockley.

Every character in the game is invented. No real resident, business or family is portrayed.

## 2. Tone and setting: a System apocalypse, not a zombie one

Path of Dragons and similar LitRPGs set the tone (Ruairi, 02:38). The System did not end the world
with plague or rot. It remade the world into something closer to a medieval fantasy realm, laid over
modern Earth. What that means on screen:
- **The land wakes up.** Growth runs wild over roads and estates. Old places of power, such as Brockley's
  stone-axe site, wake. Seabirds, seals, cattle and hounds become System beasts, some huge, some clever.
  Ruins are overgrown and strange, never gory.
- **People adapt in a medieval way.** Swords hammered from car springs, spears, bows, shields cut from
  road signs, leather and quilted armour. Survivors gather into holds, trade, and learn magic from the
  System. Levels, classes, cultivation and places of power are how people talk about the new world.
- **Modern Earth shows through.** You can still tell it is Ballycastle: the ferry terminal, the
  seafront, the lighthouse and the cottages. Phones, cars and engines mostly died when the System
  arrived. This is my proposal; it explains the swords and the rowing boats and keeps the tone
  fantasy. Ruairi decides (section 11).
- **Wonder as much as danger.** The light on Rathlin is beautiful. A newly made beast can be fought,
  avoided, tamed later or studied. The mood is closer to a wild fantasy frontier than to survival
  horror.
- **Not Walking Dead, and not Darkest Dungeon.** No zombies, no undead, no gore, and no gothic dread.
  Creatures are new life the System made, not corpses. The art direction moves the same way:
  - warm and green inside places of power;
  - a bright cold coast outside them;
  - magic shown as light, not blood.

## 3. Goals, non-goals, anti-goals

Goals for Q3, "the world's bones":
- **One simulation.** A zone is a hand-built isometric grid with the Q1 rules, and its turn clock
  always runs. When a creature turns hostile, nothing changes mode: it just starts acting toward you,
  as in Qud.
- **Linked zones and a world map, as in Qud.** You walk off an open edge into the next zone, or travel
  the world map between zones you know. You cross the sea between Rathlin and Ballycastle by boat.
- **One actor model for everyone.** The hero, NPCs and creatures all have the same parts:
  - a body with parts and wounds;
  - speed on the timeline, and a shown intent;
  - a faction, and an attitude toward you;
  - the things they carry.
- **NPCs who live lives.** Each one has a home, a daily schedule, a job and wants. You can talk to
  them, trade with them, give them things, ask for help, or hurt them. They can die, from creatures
  or at your hand. Death is permanent and remembered.
- **Items as objects.** Things lie on tiles or sit in containers. Your pack is a container.
- **The opening.** The System arrives while you are at Ballycastle harbour. You see a light rise on
  Rathlin, find a way across, claim the place of power, and meet the islanders.
- **XP once per site.** Each site pays 100 XP the first time it is resolved, never again, including
  after a reload.

Moved to a new milestone (Q4, "the hub") so that Q3 stays buildable:
- building on tiles from carried materials (Cataclysm-style construction), with Loop Hero unlocks and
  city-builder placement (the glow, neighbours, work range), and jobs at buildings;
- cultivation ranks bought at the heart.
Q3 leaves room for these in the data, and its zone and NPC rules are what Q4 builds on.

Non-goals for Q3:
- **Raids on the hub** (Ruairi: maybe later). Wild creatures still roam where they live; that is the
  world being simulated, not a raid schedule.
- **Upkeep, tides and weather.** No hunger, thirst or temperature (Ruairi: not now). Tides and weather
  may come later.
- **Followers and party members.** There is one main character. NPCs may defend themselves and
  others, but they do not join you.
- **Content beyond the bones.** No procedural zones, no vehicles beyond "a boat at a slip", and no
  equipment by body part (that comes in the depth milestone).

Anti-goals:
- **Modes.** Any place where the rules secretly differ ("in combat", "at the hub") breaks the goal.
- **Grimdark.** No zombie-apocalypse grime, and no Darkest Dungeon leftovers (section 10).
- **A world you need a wiki for.** Every tile, item, person and place explains itself on hover.
- **NPCs as furniture.** If you can't talk to them, trade with them or hurt them, they aren't done.

## 4. Constraints
- Godot 4.7.1 and typed GDScript. Rules stay scene-free under rules/; presentation reads results only.
- Deterministic: no hit rolls. Anything chosen at random uses its own seeded stream. NPC schedules are
  fixed tables.
- Saves are versioned JSON in sections: hero, lineage, settlement, world and settings. A failed write
  never replaces a good save.
- The old side-view build is retired and removed (section 10). This replaces the CLAUDE.md rule that
  kept it runnable, because that build is the source of the macabre leftovers.
- Levels come only from resolved sites.

## 5. Approaches

### How the simulation is organised (the main technical choice)
| Approach | What it means | Trade-off |
| --- | --- | --- |
| **A. One Zone simulation (recommended)** | Grow the Q1 TacticsFight into a persistent Zone: grid, actors, items, props and a timeline that always runs. Combat is just actors acting. Zones you are not in are frozen and catch up from fixed schedules when you return. | Qud's own model, and the cheapest path to "no modes". Reuses all the Q1 rules and tests. |
| B. Separate fights under a free-walk layer | You explore freely, and meeting enemies starts a fight scene. | Least change now, but it is a mode, which Ruairi's goal rules out. |
| C. Simulate every zone all the time | All zones tick together. | Most alive, but slow and hard to test, and not needed while the world is small. |

### How NPCs think
| Approach | What it means | Trade-off |
| --- | --- | --- |
| **A. A schedule, plus the enemy intent rules (recommended)** | Each NPC follows a daily schedule of places and activities. When something threatens them, they switch to the shown-intent rules that creatures use: flee, fight back or protect someone. | Readable, because you can see what anyone will do next. Deterministic and testable. |
| B. Needs-driven agents (Sims-style) | NPCs choose actions by scoring their needs. | Livelier, but harder to read and to keep deterministic. Worth revisiting later. |

I recommend A for both.

## 6. The world

### 6.1 Structure
- **The world map** is a drawn map of the north Antrim coast and Rathlin, split into regions, and each
  region holds zones. You open it from a zone edge or a slip, and only when no enemy can see you (as
  in Qud). Travel costs time, and in Q3 it is never random.
- **The Q3 zones** are hand-built, each about 24 by 16 tiles:

  | Zone | Region | What it is |
  | --- | --- | --- |
  | Ballycastle harbour | Mainland | The opening: the ferry terminal and marina, rail hounds, and Maren |
  | Ballycastle seafront | Mainland | Overgrown shops and houses, caches, a few beasts, and a way inland (blocked in Q3) |
  | Church Bay | Rathlin | The harbour village: the slip, the Boathouse and cottages. Most islanders live here |
  | Brockley | Rathlin | Uplands with the old stone-axe site, where the place of power wakes |
  | East Lighthouse | Rathlin | Cliffs, the lighthouse and its foghorn, and a huge seal bull that hunts sound |

- **The sea.** Rathlin Sound is a world-map crossing between the Ballycastle slip and the Church Bay
  slip. You need a boat at the slip you leave from. The engines died with the System, so the first
  crossing is a currach (an Irish rowing boat) at the marina.
- **Easier than Qud:**
  - every zone has a landmark you can see from its neighbours (the lighthouse, the harbour, the light
    on the hill);
  - every edge says where it leads;
  - the world map lists what you know about each place on hover;
  - the first hour has one clear route.

### 6.2 Time
- One world clock, counted in turns and shared by everything. A day is 1,440 turns, so a turn is about
  a minute outside a fight. Actions inside a fight cost ticks on the Q1 timeline, as now.
- Morning, day, evening and night drive NPC schedules. Night is darker, and light matters, as in Qud
  and Cataclysm.
- Sleeping in a bed skips to morning and heals 2 on each body part. It also clears critical condition.
  Nothing heals while you are on the move.

### 6.3 Actors: one model for you, NPCs and creatures
Every actor has:
- a body with parts and wounds (the existing Body rules);
- speed and a place on the timeline;
- an intent, shown on the map when they act toward someone;
- a faction (islanders, mainland survivors, beasts);
- an attitude toward you, from -2 to +2;
- an inventory;
- behaviour tags (hunts sound, tracks the hero, flees when hurt).

Attitude works as in Qud. It moves with the deeds the journal records: helping, giving gifts, finishing
a job someone asked for, hurting one of theirs, or stealing. When someone's attitude reaches -2 they
turn hostile, and others of their faction who saw it shift by one.

### 6.4 NPCs who live lives
- Each NPC has:
  - a name and a home tile;
  - a schedule: where they are and what they do at each time of day;
  - a job, such as fishing at the slip, mending at the Boathouse or keeping the light;
  - one want;
  - something to say about each place they know.
- In a threat (a hostile actor in sight), an NPC switches to the shown-intent rules. Most flee toward
  home; some fight back; a few protect others. Their intents are drawn like a creature's, so you can
  see who needs saving.
- One "interact" action covers everything, as in Qud:
  - talk, on topics such as this place, the System, what they want, and their job;
  - trade items, with prices set by attitude;
  - give an item, which can meet their want;
  - ask for something they can do: patch a wound, open the Boathouse, lend the boat;
  - attack them, under the same rules as any fight.
- Death is permanent. A dead NPC drops what they carried and their home stays empty. The journal
  records how they died and who saw it, and the people they lived with mention it.
- The Q3 NPCs, all invented:
  - Maren, a ferry mechanic, trapped at Ballycastle harbour;
  - at Church Bay: Siobhán, who runs the Boathouse; Cathal, a fisherman; and Dev, a pharmacy student
    who was visiting when the System arrived;
  - Niamh, the lighthouse keeper's assistant, kept inside the lighthouse by the seal bull.
  That makes five people, each with a schedule, a want and a job.

### 6.5 Items and containers
- Items are objects on tiles, in containers or in inventories. You can pick them up, drop, throw, give,
  trade and use them. The Q1 rocks and noisemakers become real items you find.
- Medieval-style gear exists as items, made from modern scrap: a spring-steel blade, a signpost
  shield, a sling. In Q3 it changes only what the existing strike and throw rules use. Equipment by
  body part comes in the depth milestone.
- The resources for the hub milestone (scrap, timber, cloth) already exist as items you can carry and
  store.
- Your pack is a container with 6 slots, each holding a stack of up to 5. If you die, the pack stays
  where you fell.

### 6.6 The opening and the sites

| Site | Objective that resolves it | XP |
| --- | --- | --- |
| Ballycastle harbour | Down the hounds, or get Maren out of the ticket office alive | 100 |
| The place of power (Brockley) | Claim the heart: beat or lure away its guardian, then stand on it for a turn | 100 |
| East Lighthouse | Get Niamh out, or down the seal bull | 100 |
| Ballycastle seafront | No objective in Q3; a connecting zone | 0 |
| Church Bay | No objective; the islanders' home | 0 |

- **The start.** You are at Ballycastle harbour when the System arrives. The rail hounds teach the
  basics, and the marina has a currach. Across the Sound, a green-gold light rises over Rathlin.
- **The islanders.** They are wary at first, with attitude 0, and they tell you about the light.
- **The guardian.** It stands at the heart: a slow, moss-and-stone giant that hunts sound, newly woken.
- **The claim.** Claiming the heart pays 100 XP and a practice mark, and makes the place of power
  yours. In Q3 the heart tile is a safe tile that beasts will not enter. The build screen opens there
  in Q4.
- **Total XP.** The three resolvable sites give 300 XP, which is level 4. The class gate at level 5
  arrives with Q4's content.
- **Going back.** You can return to a resolved site. Its dead stay dead and nothing pays twice.

### 6.7 Death
The hero's pack drops where they fell. The world keeps everything else: living and dead NPCs, zone
changes and resolved sites. A new survivor with the default build starts at Church Bay at level 1.
Lineage fields are reserved; there is no heir screen yet.

### 6.8 Saves
- One file for the game, at version 3. Its sections are hero, lineage (reserved), settlement (the place
  of power, and what is built from Q4), world and settings.
- The world section holds:
  - the clock and the current zone;
  - each visited zone's changes;
  - each NPC's state (alive or dead, where they are, attitude, what they carry);
  - resolved sites and dropped packs.
- A site's resolution and its reward are written in one save, and resolved site ids are checked
  before any reward. Writes go to a temporary file that is then renamed.
- The retired side-view build's version 2 saves are not imported, because that build is being removed.

## 7. Screens
- **The zone screen** is the one screen: the Q2 isometric view, with edges marked, the clock, the pack,
  and hover help on every tile, item and actor. Talking and trading open a small panel over it. The
  world does not pause unless you are choosing.
- **The world map** shows the drawn coast and island with named places, what you know about each on
  hover, and travel by click.

## 8. How the Q3 gate is tested
- You can walk from Ballycastle harbour to the place of power. The only transitions are zone edges and
  the boat crossing, and nothing changes scene between exploring and fighting (a rules test plus a
  capture).
- You can talk to an NPC, trade with them, give them an item, hurt them and kill them. Each of these
  changes what they and their neighbours do and say, and a death survives save and load.
- An NPC under threat shows intents and follows them exactly, like an enemy.
- Off-screen zones catch up from their schedules. The same choices give the same save, byte for byte.
- A reload test shows XP and marks are paid once per site.
- Hover coverage: every tile, item, actor, edge and world-map place explains itself.
- Ruairi walks the opening and says whether it feels like one world and reads clearly. Agents cannot
  judge that.

## 9. Milestones after this (proposed reorder)
- **Q3, the world's bones:** this document.
- **Q4, the hub:** building on Rathlin with Loop Hero unlocks and city-builder placement, adapted to
  Rathlin's real cottages and slip (revision 2's sections 5.3 to 5.5). Jobs for islanders, cultivation
  at the heart, and enough content to reach the class gate.
- **Q5 to Q7:** Qud and Cataclysm depth (old Q4), later decisions (old Q5), then look, sound and the
  first hour (old Q6).

## 10. Removing the macabre leftovers (asked for at 02:35; separate from Q3's gate)
- **The bell garden** is removed entirely. Its sound-luring idea moves to the East Lighthouse, with a
  foghorn prop and a seal bull. In the Q2 code this means:
  - the bell garden site is removed;
  - its "bronze warden" and "bronze bell" names go;
  - its sprites and tests are replaced.
- **"Death's Door"** becomes "critical condition" everywhere in the grid build. The rule is the same:
  at 0 on a vital part, the next blow there kills.
- **The retired side-view build** holds most of the Darkest Dungeon content, and it is removed. That
  covers:
  - the moth procession, curios, Hush Orchard, Lantern Ribs, Borrowed Peal and the other evolution
    offers;
  - the old encounters, the tram depot, and the M3 to M4 loop with its scenes, tests and docs.
  The body rules and the deed log that the grid build still uses move to their own folders first.
- **README and CLAUDE.md:** rewrite the README, drop Darkest Dungeon from the CLAUDE.md references, and
  add the System-apocalypse tone.
- **What stays:** origins and bloodlines, which read as modern and System-made rather than macabre.

## 11. Open questions for Ruairi
1. Do you approve this revision? It covers one Zone simulation, NPCs on schedules with shown intents,
   and the System-fantasy tone, and it moves hub building to a new Q4 so that Q3 can do the world's
   bones properly.
2. Did phones, cars and engines die when the System arrived? That is my proposal, for the
   swords-and-boats tone. Or does some modern technology still work?
3. Is Brockley (the stone-axe site) the right place of power? Bruce's Cave or Slieveard are the other
   options, or somewhere else on Rathlin.
4. Should NPCs ever be able to follow you, as Qud's companions and Cataclysm's followers do? Q3 says
   no, to keep one main character.

## 12. What still holds from revisions 1 and 2
- **The loop check:** an always-visible "what's next", rewards tied to deeds, and people with wants.
- **The pre-mortem:** the save and scope risks still apply. The new top risk is the Zone refactor, so
  it is built first, in slices that keep every Q1 test green.
- **The builder check:** its answers about XP once per site, the dropped pack, healing in bed and the
  separate save version still apply. Its answers about raids, tides, escorts and buildings that block
  no longer do.
