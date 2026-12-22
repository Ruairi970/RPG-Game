# Milestones

M1-M4 built a side-view Darkest Dungeon-style game (PRs 1-4). On 2026-12-20 Ruairi pivoted twice:
growth follows his progression brief (docs/design/progression.md), and gameplay becomes Caves of Qud
and Cataclysm style in isometric 2.5D with an HD-2D feel, still in Godot. The world stays Earth, with a
hub you claim and grow, like Elijah's start in Path of Dragons. The old milestones are history; the
cycle below replaces them. Q3 to Q9 follow the approved Qud-bones design
(docs/superpowers/specs/2026-12-20-qud-bones-design.md, section 6). Every milestone still stops for Ruairi before the next one starts.

| Milestone | Goal | Gate |
| --- | --- | --- |
| P0 Growth rules | Attributes, aspects, archetypes, deed journal, classes earned at the level 5 gate (view-independent) | Done: test/rules/progression_test.gd |
| Q1 Grid rules core | Tile grid with walls, water, rubble and height; line of sight; paths; a speed timeline; enemies that show their next action; body-part attacks, throwing and the archetype actions using the attributes and energy | A hand-built site plays end to end in headless tests; the same trace replays identically; every shown attack is exactly what happens |
| Q2 Isometric graybox | Godot 3D scene with an angled camera, block tiles, placeholder pixel billboards, light, depth of field and bloom; click to move and act; hover explains every tile, enemy and action | Ruairi plays one fight and says whether it reads clearly; screenshots in docs/evidence/q2 |
| Q3 Bones 1: entities and one living zone (merged 2026-12-20, PR 6; Ruairi watched clips) | The engine in section 5. Church Bay as one hand-built zone: an islander on a schedule, a beast, the energy timeline, a goal stack with shown intents, the fixed penetration rule against per-part armour, throwing anything | Walk Church Bay. An islander follows their day. A beast comes; the islander flees; you throw a rock; every number shows on hover. Save and load match byte for byte |
| Q4 Bones 2: many zones, factions and talk (built 2026-12-20; gate run is an automated test, awaiting Ruairi) | Zone edges and the world map (Ballycastle harbour and seafront, the Sound, Church Bay, the East Lighthouse, the place of power), frozen zones that catch up, factions and opinions, conversations, trade, asking someone to follow, the introduction quest | Escape the harbour, cross, anger one islander and see their faction shift, trade, kill an NPC and see it remembered across zones and saves, ask one to follow and give them a spear |
| Q5 Bones 3: closing the Qud gaps (built 2026-12-20, PR 7) | Qud's goal stack, weapon classes with shown crits and riders, slings and bows, severing, the salt rite (water ritual), tradeable secrets and gossip, prices by presence and restock, searching, terrain travel time, Qud-style character creation; hooks for Q6 (Ruairi 2026-12-20 11:23) | One run: create a survivor, share the rite and buy a secret, find a cache, shoot a hound, land a crit, travel, see a restock |
| Q6 Bones 4: materials and interactions | Liquids, temperature and fire, lightning magic through water, destructible walls, light and night, containers and weight, salvage, one learned recipe, item mods, equipment slots, hostiles following you between zones; sneaking (Cataclysm-style, Ruairi 17:29) and a starting kit for each archetype as Qud's callings have | Three unscripted ways past the seal bull: fire (oil and a torch), lightning (wet rocks) and talk or luring |
| Q7 The hub | Revision 2 of the island design, now on the entity engine: building on tiles, Loop Hero unlocks, city-builder placement, islanders' jobs, cultivation at the place of power | Two different layouts change the next trip out |
| Generated histories and names (after Q7; its place in the order is set when Q7 closes) | Relics and places get their own written history each game, from seeded events and sentence templates. Maps stay hand-built (Ruairi 2026-12-22 01:12) | To be written with its plan |
| Q8 LitRPG depth | Classes on the grid, origin and bloodline verbs, mutations as earned powers, specialisation and evolution | Two survivors from the same start reach different classes through play |
| Q9 Look, sound and first hour | HD-2D art (less cartoony, Octopath-like), audio, onboarding, accessibility, outside playtests | A newcomer finishes the first hour without help |
