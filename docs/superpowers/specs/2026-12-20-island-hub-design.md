# Q3 design: the island hub (revision 2)

Status: revision 2, for Ruairi's approval (2026-12-20). Nothing in this document is built yet.
Revision 1 proposed tides, raids and a small set of buildings. Ruairi then decided (02:27):
- "The island as a grid map just like anywhere else in the world, again take inspiration from caves of
  Qud for world design, but improve the visual direction and approachability."
- "As for the base building, take inspiration from the hub world of loop hero and from city
  builder/management games."
- "Regular raids are not necessary at the moment, but may be a goal in the future."
The specialist passes behind revision 1 are in docs/plans/q3-island-hub-passes.md; section 10 below
says what changed in them.

## 1. Intent

The start should feel like Elijah's in Path of Dragons: you find a place of power, claim it and grow it
into a hub that others come to. The hub is an island close to the mainland. The island is not a
separate menu: it is one more place in a world built the way Caves of Qud builds its world, out of
grid maps you walk between, but easier to read and better looking. Building the hub takes its
structure from Loop Hero's camp (what you bring back builds things that unlock new things out in the
world) and from city builders (placing buildings on a map, people who work them, limited good ground).

Pillar 4 (the hub is a decision) is the point of this milestone. Pillar 5 (deep but readable) decides
how the world and the building screen look and explain themselves.

Milestone gate (docs/design/milestones.md): two different hub layouts change the next outing, and
nothing pays twice on reload.

## 2. Goals, non-goals, anti-goals

Goals
- One world made of hand-built zones. A zone is one isometric grid map with the Q1 rules. You walk off
  a zone's edge into the next one. A world map shows the zones you know and lets you travel between
  zones you have visited.
- The island is a zone like any other. You claim its heart in a fight there, then build on that same
  ground.
- Base building: buildings with footprints placed on island tiles, built from resources you carry home.
  Each building unlocks something new for outings. Survivors live in it and work its buildings.
- The place of power has a glow around the heart. Some buildings only work inside the glow, and the
  glow limits cultivation ranks.
- 100 XP the first time each site is resolved, never again, including after a reload.

Non-goals for Q3 (deferred, not rejected)
- Raids and island defence (Ruairi: maybe a future goal). The data leaves room for them, nothing more.
- Tides. Revision 1 added them; Ruairi did not ask for them, and without raids or a day pressure they
  add little. The causeway is always open. Possible later, with weather.
- Hunger, thirst and temperature (Ruairi: not now).
- Survivors who fight or come along (one main character).
- Procedural zones (hand-built for now, a CLAUDE.md non-goal). Qud's structure, not its generation.
- Equipment by body part, crafting depth, mutations on the grid (Q4); Core rank, specialisation,
  evolution (Q5); heir screens (data fields only); real art and sound (Q6).

Anti-goals (would count as failure even if it works)
- Buildings that only make numbers bigger. Each one must unlock or change a choice on the next outing.
- A world you need a wiki for. Every zone, tile, building, resource and survivor explains itself on
  hover, and the world map says what you know about each place.
- Busywork. No upkeep chores, no daily tax, no timer. Time passes when you sleep.
- Losing progress for good. Death drops the pack where you fell; the island and its people stay.

## 3. Constraints
- Godot 4.7.1, typed GDScript; rules stay scene-free under rules/; presentation reads results only.
- Deterministic: no hit rolls; anything random uses its own seeded stream.
- Saves are versioned JSON with sections (hero, lineage, settlement, expedition, settings). Never
  overwrite a good save with a failed write. Old saves must still load.
- The old side-view build (rules/combat, rules/expedition, rules/settlement, game/) stays runnable and is
  not extended. New code goes in rules/world/, rules/hub/ and game/iso/.
- Levels come only from resolved sites (CLAUDE.md growth layers).
- CLAUDE.md non-goal: no percentage-bonus progression. Buildings unlock things; they do not add percent.

## 4. Approaches

### How the world is put together (settled by Ruairi: a grid map like anywhere else, Qud-style)
| Approach | What it means | Trade-off |
| --- | --- | --- |
| **A. Linked zones and a world map (chosen)** | Each place is a zone; zone edges lead to neighbours; a world map for travel between visited zones, as Qud does with its zones and world map. | Most like Qud and what Ruairi asked for. Needs zone transitions, a world map screen and per-zone saved state. |
| B. One large continuous map | The island and the coast as one big grid. | Simple to save, but the iso view and its cutaway struggle with size, and every new place grows one map. |
| C. Sites picked from a list | Zones only exist as separate fights. | Cheapest, but the island stops being "a grid map like anywhere else". |

### How base building works (settled by Ruairi: Loop Hero's camp plus city builders)
| Approach | What it means | Trade-off |
| --- | --- | --- |
| **A. Placed buildings, unlocks, workers (recommended)** | Free placement with footprints on island tiles; each building and each tier unlocks something for outings (Loop Hero); survivors live in beds and work buildings; the glow limits where some buildings go (city builder). | Uses both references. Placement matters through the glow, footprints and neighbours. |
| B. Loop Hero only | Buildings in fixed camp slots, unlocks only. | Simpler, but placement does nothing, which loses the city-builder half. |
| C. City builder only | Production chains and worker counts, no unlocks. | Placement matters, but buildings turn into number-raisers, which the pillars forbid. |

Recommendation: A for both. The rest of this document describes A and A.

## 5. The design

### 5.1 The world (Qud structure, more approachable)
- The world map is a grid of regions, as in Qud. Each region holds one or more zones. Q3 builds a small
  piece of coast: the island, the causeway, the harbour, the tram platform and the station bell garden.
  Five zones in four regions.
- A zone is a hand-built isometric grid map, about 24 by 16 tiles, with the Q1 rules. Each zone edge is
  either blocked (cliff, deep sea) or leads to the neighbouring zone. Walking onto an open edge tile
  takes you there, as in Qud, and enemies do not follow in Q3. You cannot open the world map while an
  enemy can see you (as in Qud), but you can always walk off an open edge.
- World map travel: from a zone edge or the island's jetty, open the world map and pick a visited zone;
  you arrive at its matching edge. Travel takes time (counts toward the next sleep) but is never random:
  no getting lost in Q3.
- Zones keep their state: dead enemies stay dead, caches stay emptied, doors stay opened.
- What makes it more approachable than Qud:
  - Each zone has one landmark you can see from its neighbours (the island's light, the harbour crane,
    the station clock), so you know where things are without a map key.
  - The world map is a drawn map with named places and icons, not glyphs. Hovering a place lists what
    you know there: threats seen, caches left, survivors met, whether it is resolved.
  - Every zone edge shows where it leads before you step on it.
  - The first hour has a single obvious route (platform to causeway to island), with the rest of the
    coast visible but optional.
- Visual direction: the Q2 HD-2D setup (art-direction.md), with a cold coastal palette outside the glow
  and warm light inside it, so home reads as home from across the water.

### 5.2 The opening
- Zone 1, the tram platform: the existing fight, rebuilt as a zone. You can escape by the exit to the
  coast road while the hounds live. Downing them later resolves the platform.
- From the coast you see the island's light. The causeway zone has a few weak threats and a cache: it
  teaches walking between zones and picking up resources.
- The island zone: a Heart Warden (slow, heavy, hunts sound) stands at the heart, a well in a ruined
  priory yard. Beat it, or lure it away with noise and stand on the heart for one turn, to claim it.
  The claim counts as a resolved site: 100 XP, one practice mark. The heart's glow appears (radius 3)
  and the build screen opens.

### 5.3 Resources and carrying
- Three resources for Q3, found in caches, on enemies and as salvage from objects in zones:
  scrap (metal and parts), timber (wood, pallets, furniture), cloth (sails, seats, clothes). A fourth,
  shards (System crystals from System-touched enemies), is spent only on the heart.
- The pack has 6 slots: each holds a stack of up to 5 of one resource, or one item kind. A full pack means choosing
  what to leave, so a long trip and a short trip differ.
- At home you empty the pack into the stockpile. If the hero dies, the pack stays where they fell, as
  a cache that the next survivor can recover.

### 5.4 Buildings (Loop Hero unlocks on a city-builder map)
- Placing: open build mode on the island; buildings have footprints (1x1, 2x1 or 2x2); valid tiles light
  up; hovering shows exactly what the building would unlock and any placement rule it meets or misses,
  before you pay. Buildings block walking. Moving a building is free; removing returns half the cost.
- Tiers: each building has up to 2 tiers in Q3; each tier unlocks a new thing, never a bigger number.
- Free order: there is no tech tree to follow; any building can be built once its needs are met (a
  Loop Hero lesson: exploring the order is part of the fun).
- Placement rules that make layout matter (city-builder half):
  - The glow: shrine buildings must stand inside the heart's glow, and the glow is small. Good ground
    is limited, so every placement inside it is a choice.
  - Neighbours: some unlocks need two buildings side by side (example: a workbench next to the forge can
    make crowbars).
  - Beds: a survivor works only a building within 6 steps of their bed.

Q3 set:
| Building | Footprint | Cost | Tier 1 unlocks | Tier 2 unlocks |
| --- | --- | --- | --- | --- |
| Shelter | 2x1 | 3 timber, 1 cloth | 2 beds, so survivors can stay | 2 more beds; survivors drawn by the light can arrive |
| Stockpile | 2x2 | 4 timber | Lifts the cap of 10 per resource (without it, extra is left at the jetty and lost on sleep) | A saved pack plan, filled for you before you leave |
| Workbench | 1x1 | 2 scrap, 2 timber | Make rocks and noisemakers | Bandages (with Dev working it) |
| Forge | 2x1 | 4 scrap, 2 timber | Crowbars: open barred doors and caches in zones; with a workbench next to it, caltrops (thrown, the tile costs 3 to enter) | Grip tape: a crippled arm can still Hold |
| Lookout | 1x1 | 3 timber | The world map shows enemies in zones next to visited ones | Shows caches too |
| Jetty | 1x1, on the shore | 4 timber, 2 scrap | Needs Maren: boat travel from the island to the harbour on the world map | Boat to the tram platform |
| Heart shrine | 1x1, on the heart | 3 shards | Glow radius 4 and cultivation rank 2 | Glow radius 5 (rank 3 waits for Q5) |
| Infirmary | 2x1, inside the glow | 2 cloth, 2 timber | Sleeping heals 1 more on each part; with Dev, removes a wound | Treats crippled limbs overnight |

### 5.5 Survivors (management half)
- Two are written for Q3 and rescued at sites; a third arrives on her own once the shelter reaches
  tier 2 (others come to the hub, as in Path of Dragons).
- Each survivor has a bed, one need and one skill. Assign them to a building within 6 steps of their
  bed. A building that needs a worker does nothing without one. Each sleep, every worked building does
  its job once (makes one item, heals, keeps a boat ready).
- A survivor whose need goes unmet for 3 sleeps leaves for the mainland. You can find them again where
  they were rescued. They never fight, never come along, and cannot die in Q3.

| Survivor | Found at | Need | Skill |
| --- | --- | --- | --- |
| Maren, a ferry mechanic | Harbour ticket office (escort out) | A bed | Works the jetty or the forge |
| Dev, a pharmacy student | Bell garden (escort out) | A bed not next to the forge (noise) | Works the infirmary or the workbench |
| Ilse, a carpenter | Arrives after the shelter reaches tier 2 | A bed inside the glow | Works the workbench; tier 2 of every building except the shelter needs her |

### 5.6 Time
- There is no day timer. Time moves when you act on a grid (as in Q1) and when you travel on the world
  map. A day ends when you sleep in a bed on the island.
- Sleeping heals 2 on every body part, clears Death's Door, and uncripples a part once it is back above
  half. Buildings do their jobs, survivor needs are checked, and the game saves.
- Nothing heals while you are away from the island, and you may set out wounded.

### 5.7 Cultivation and the place of power
- Practice marks: one per resolved site (docs/design/progression.md). Body, Mind and Soul ranks cost 1,
  2 and 3 marks and can be bought only at the heart.
- The highest rank equals the heart's tier: rank 1 after the claim, rank 2 with the shrine.
- Effects are the existing ones in Attributes.derive.

### 5.8 Sites in Q3 and XP
| Site (zone) | Objective that resolves it | Notes |
| --- | --- | --- |
| Island heart | Claim the heart | 100 XP on day 1 |
| Tram platform | Down both hounds | Escape is allowed on the first visit |
| Bell garden | Escort Dev to the zone edge | The warden is optional |
| Harbour | Escort Maren to the zone edge | New zone |
| Causeway | No objective | A connecting zone; pays no XP |

Four resolvable sites give 400 XP, exactly level 5, so the class gate is reachable in Q3. If an escorted
survivor is hit to 0, they cannot go on: you must leave, and they wait to be tried again. Returning to a
resolved zone is allowed. Its enemies stay gone and nothing pays again.

### 5.9 Death
The hero's pack drops where they fell. The island, buildings, stockpile, survivors and resolved sites
stay. A new survivor with Q2's default build wakes on the island at level 1; their level, class,
attributes, ranks, marks and journal are their own. Lineage fields are reserved; no heir screen yet.

### 5.10 Saves
- One file for the island game, separate from the old build's slot, version 3; the old build keeps
  version 2 and is untouched. An old version 2 save is not imported.
- Sections: hero (with cultivation ranks and unspent marks), lineage (reserved), settlement (island:
  buildings with position, tier and worker; stockpile; survivors; heart tier), world (current zone and
  position, visited zones, each zone's changed state, resolved sites, dropped packs), settings.
- A site's resolution and its reward are written in one save; resolved site ids are checked before any
  reward, so a reload never pays twice. Writes go to a temporary file and are renamed.

### 5.11 Screens
- Zone screen: the Q2 isometric view for every zone, with zone-edge markers, the pack, and hover help.
- Build mode (on the island only): a footprint ghost that snaps to tiles, green or red with the reason,
  the unlock preview, and the cost from the stockpile.
- People panel: each survivor's bed, need, skill and job; drag to assign.
- World map: drawn coast, named places, icons, what you know on hover, travel by click.

## 6. How the gate is tested
- Rules tests (headless): two scripted island layouts (jetty and infirmary, against forge next to
  workbench and lookout) give a different next outing: route (boat or causeway), pack contents, world
  map knowledge, and the hero's healed state.
- Placement tests: shrine only inside the glow; neighbour unlocks only when touching; a survivor only
  works within 6 steps of their bed.
- Reload test: resolve a site, save, reload, resolve again: XP and marks are paid once.
- Zone tests: walking onto an open edge moves you to the right tile of the neighbour; you cannot leave
  with an enemy in sight; zone state survives leaving and returning, and a save and load.
- Determinism: the same seed and the same choices give the same save, byte for byte.
- Hover coverage: every zone tile, edge, building, survivor and world map place has hover text.
- Screenshots of a zone, the build mode and the world map into docs/evidence/q3, labelled as automated
  captures.
- Ruairi plays from the platform to the first building and says whether it reads and feels right.
  Agents cannot judge that.

## 7. Left to the builder
Exact zone layouts, tile ids and edge pairings; enemy numbers in the new zones; cache contents; hover
wording; screen layout; class and file names under rules/world/, rules/hub/ and game/iso/; the drawn
look of the world map (placeholder art is fine).

## 8. Open questions for Ruairi
1. Approve this revision (linked zones with a world map; placed buildings with unlocks and survivor
   workers; no raids or tides for now).
2. Is there a real tidal island you have in mind (Lindisfarne and St Michael's Mount have causeways), or
   an invented one on a recognisable coast?
3. Can survivors ever die later, or only leave? Q3 keeps them alive.

## 9. Calls I made (check these)
- Tides dropped from Q3 along with raids.
- Time passes only by acting and travelling; a day ends when you sleep on the island.
- Three resources plus shards; pack slots; the pack drops on death and can be recovered.
- Free build order with tiers that unlock, never percentages.
- Survivors cannot die in Q3; a third arrives without a rescue once there are spare beds.
- Starting numbers (costs, glow radius, 6-step work range, healing) are first guesses for play.

## 10. What changed in the planning passes
- Loop check: the goal is now "what can I unlock next" plus sites to resolve, shown on the island and
  the world map; raids are gone as a goal, so the loop's pressure is wounds, the pack, and survivors'
  needs. Rewards stay tied to deeds.
- Pacing: without raids, the curve is set by sites; home visits are the low beats.
- Pre-mortem: "raids feel like a tax" is gone. New top risks: zone transitions and per-zone saves grow
  bigger than planned; and placement may still not matter enough without raids. Prevention: the glow,
  neighbour and bed-range rules each get a test where the other layout fails.
- Scope check: REDUCE. Cut order if Q3 runs long: tier 2 of every building, then the lookout, then
  Ilse, then boat travel.
