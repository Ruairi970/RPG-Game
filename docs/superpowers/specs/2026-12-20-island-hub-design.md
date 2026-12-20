# Q3 design: the island hub

Status: draft for Ruairi's approval (2026-12-20). Nothing in this document is built yet.
Companion: the specialist passes behind it (loop check, level brief, pacing, survivor and incursion
specs, pre-mortem, scope check) are in docs/plans/q3-island-hub-passes.md.

## 1. Intent

Ruairi wants the start to feel like Elijah's in Path of Dragons: you find a place of power, claim it and
grow it into a hub that others come to. The hub is an island close to the mainland (Ruairi,
2026-12-20). Q3 turns the two Q2 fights into a game you can come back to: days pass, you cross to
the mainland, resolve a site, come home and decide what to build and whom to shelter, and the island
has to be defended.

Why it matters for the pillars: pillar 4 (the hub is a decision) lives or dies here, and pillar 2 (real
stakes) gets its long-term pressure from the people on the island and the incursions.

Milestone gate (docs/design/milestones.md): two different hub layouts change the next outing, and
nothing pays twice on reload.

## 2. Goals, non-goals, anti-goals

Goals
- A short opening: the System arrives while you are on the mainland, you see the island's light, cross
  at low tide and claim its heart in a fight on the island grid.
- The island is a hand-built isometric tile map, drawn and played with the same grid rules as the sites.
- Buildings sit on island tiles. Each one answers one mainland problem and says so before you build it.
- A day clock with a tide calendar. One outing takes one day.
- Survivors: specific people rescued at sites, each with one need and one gift.
- Incursions announced days ahead, fought on the island grid where your buildings are the terrain.
- The place of power limits cultivation ranks; building on it raises the limit.
- 100 XP the first time each site is resolved, never again, including after a reload.

Non-goals for Q3 (deferred, not rejected)
- Weather, hunger and thirst, temperature (Ruairi: not now).
- Survivors who fight or come on outings (one main character; party rosters are a non-goal).
- Equipment by body part, crafting recipes, mutations on the grid (Q4).
- Core rank, specialisation, evolution (Q5).
- Heir and succession screens (data fields only, per CLAUDE.md).
- A walkable mainland overworld; procedural maps; real art and sound (Q6).

Anti-goals (would count as failure even if it works)
- A hub that is a menu of upgrades with bigger numbers. Every building must enable or change a
  decision on the next outing or the next defence.
- Incursions that feel like a tax: random, unannounced, or able to destroy progress for good.
- A day clock that punishes slow players. Waiting is allowed; the clock creates choices, not a timer.
- Anything a newcomer has to look up. Every tile, building, survivor and calendar entry explains itself
  on hover.

## 3. Constraints
- Godot 4.7.1, typed GDScript; rules stay scene-free under rules/; presentation reads results only.
- Deterministic: the tide calendar and incursion schedule come from fixed tables, not dice. Any random
  pick uses its own seeded stream.
- Saves are versioned JSON split into hero, lineage, settlement, expedition, settings. Never overwrite a
  good save with a failed write. Old saves must still load (no break in save compatibility).
- The old side-view build (rules/combat, rules/expedition, rules/settlement, game/) stays runnable and is
  not extended. The island hub is new code under rules/hub/ and game/iso/.
- Levels come only from resolved sites (CLAUDE.md growth layers). Defending the island records deeds
  and pays salvage, not XP.

## 4. Approaches

### How the island is made (the main choice)
| Approach | What it means | Trade-off |
| --- | --- | --- |
| **A. The island is a grid map (recommended)** | One hand-built isometric map. You place buildings on tiles; incursions are fought on that map with the Q1 rules. | Most work, but layout really matters: where the shelter and barricades stand changes who gets hurt and which way enemies walk. Reuses TileGrid, TacticsFight and the iso view. |
| B. The island is a build menu | Four or so slots, like the retired tram depot; incursions are separate fight maps. | Cheapest, but layout never matters, so pillar 4 shrinks to "which upgrade", which is what Ruairi disliked about per-run offers. |
| C. Grid map, but incursions resolved by numbers | Buildings on a map, defence settled by a strength comparison. | Cheaper fights, but home defence stops being a puzzle (pillar 3) and the map becomes decoration. |

Recommendation: A. It is the only one where "two different hub layouts change the next outing" is true
by construction rather than by bolted-on bonuses.

### How the crossing works
| Approach | What it means | Trade-off |
| --- | --- | --- |
| **a. Tide calendar (recommended)** | Each day is low tide (walk the causeway, carry a full pack) or high tide (only by boat, which needs the dock and carries less). The next 7 days are always shown. | A real choice every morning with no extra fight; early high-tide days become natural home days. |
| b. A short grid fight on every crossing | The causeway is a small map each time. | Repetitive within a few days; punishes going out. |
| c. No crossing rule | The island is only scenery. | Drops the tides and what-you-carry that Ruairi asked to matter (docs/design/hub.md). |

Recommendation: a. A rare crossing event (a fog day, a stranded traveller) can be added later without
changing the rule.

## 5. The design (approach A with crossing a)

### 5.1 A day
1. Morning on the island: build, repair or move a building (salvage costs only, no action limit); spend
   practice marks on cultivation; check the calendar.
2. Choose one: **go out** (cross by the tide's route to one mainland site, play it, return at dusk) or
   **stay** (rest heals wounds; if an incursion lands today you fight it on the island).
3. Dusk: survivors' gifts take effect, incursions that landed while you were away resolve, the next
   day's warnings appear, the game saves.

The "what's next" panel is always on screen at the hub: day number, the 7-day tide strip, incursion
warnings with day, landing beach and who is coming, the sites you know, and progress toward the level 5
class gate. Hovering any entry explains it.

### 5.2 The island map
Hand-built, about 18 by 12 tiles. Deep sea around it (a new tile: cannot be walked, does not block
sight). A causeway runs south to the mainland and is only walkable at low tide. Three landing beaches
(north beach, east rocks, causeway foot) are where incursions come ashore. The heart of the island is
one tile: the place of power, a well in a ruined priory yard (placeholder; Ruairi may have a real
tidal island in mind, see section 8). Starting terrain: priory walls, rubble, a low wall or two,
rock pools (shallow water). Sketch, not final:

```
%%%%%%%%%%%%%%%%%%
%%%%..N.##....%%%%
%%%......#.....%%%
%%.....:....*..E%%
%%..##.......:..%%
%%...#....=.....%%
%%%.............%%
%%%%.....:...%%%%%
%%%%%%..==..%%%%%%
%%%%%%%.C..%%%%%%%
%%%%%%%%..%%%%%%%%   causeway to the mainland
```
`%` deep sea, `*` the heart, N/E/C landing beaches.

### 5.3 Claiming the heart (the opening)
- Day 0, mainland: the existing platform fight is the first fight (teaches moving, intents, striking).
- From the platform you see the island's light. Crossing at low tide teaches the tide strip.
- On the island, a Heart Warden (a slow guardian that hunts sound, like the bronze warden) stands at
  the heart. Beating it, or luring it off the heart tile and standing on it for one turn, claims the
  island. Claiming counts as the first resolved site: 100 XP, one practice mark, hub density 1.
- From then on the island is home: the map you fought on is the map you build on.

### 5.4 Buildings (Q3 set)
Each building takes one tile (the shelter takes two in a row), costs salvage, and has a short plain
description of the mainland problem it answers, shown at the tile before you build.

| Building | Cost | What it changes | Answers |
| --- | --- | --- | --- |
| Shelter | 3 | Two beds. A survivor without a bed camps in the open and is exposed in incursions. | People need somewhere safe to stay |
| Workbench | 3 | Each morning turn 1 salvage into a rock, a noisemaker or a bandage for the pack. | Running out of tools on the mainland |
| Dock | 4 | Lets you cross at high tide by boat (pack limited to 4 slots). Needs Maren (below). | Losing high-tide days |
| Barricade | 1 | A low wall tile: blocks walking, not sight. | Enemies walking straight to the shelter |
| Watch fire | 2 | Incursion warnings come one day earlier and show the exact landing tiles. | Being surprised |
| Meditation stone | 5, on the heart only | Hub density 2: cultivation ranks up to 2. | Hitting the rank limit |

Moving a building is free once a day; reclaiming returns half its cost. A damaged building stops
working until repaired (half its cost). Nothing is lost for good.

### 5.5 Cultivation and the place of power
- Practice marks: one per resolved site (docs/design/progression.md).
- Body, Mind and Soul ranks cost 1, 2 and 3 marks and are bought only at the hub.
- The highest rank you can buy equals hub density: 1 after the claim, 2 with the meditation stone.
  Density 3 waits for Q5 with Core.
- Effects are the existing ones in Attributes.derive (Body multiplies S, D and C; Mind raises energy
  gathered; Soul raises energy processed and max cast).

### 5.6 The pack and the crossing
- The pack has slots: 6 by causeway, 4 by boat. Rocks, noisemakers and bandages each take a slot.
- Salvage brought home: all of it by causeway, at most 4 by boat.
- Low and high tide follow a fixed repeating pattern shown 7 days ahead (start: L L H L H H L).
- Without a dock, a high-tide day is a home day.

### 5.7 Survivors (Q3: two people)
Each is rescued at a site (a "reach and escort out" objective on that site), then lives on the island.
They never fight or come on outings.

| Survivor | Found at | Needs | Gift |
| --- | --- | --- | --- |
| Maren, a ferry mechanic | Harbour (new site) | A bed | The dock can be built; once a day she repairs one damaged building for free |
| Dev, a pharmacy student | Bell garden | A bed not next to a barricade (noise keeps them up) | The workbench can make bandages; rest days heal one extra point on every part |

A survivor without a met need for 3 dusks leaves for the mainland and can be invited back from the
site where they were found. In an incursion, survivors are on the map: in a bed they are safe unless
their building is damaged; camping in the open they can be targeted. A hurt survivor's gift stops for
2 days. Survivors never die in Q3 (my call; dying survivors is a bigger tone decision for Ruairi).

### 5.8 Incursions
- Each comes from a source: the hound den (tied to the platform site) and the sea (no site; grows
  slowly). Clearing a source's site ends its incursions, so outings are also defence.
- Each warning shows the day, the beach, and exactly who is coming, 3 days ahead (4 with a watch fire).
- If you stay, you fight on the island grid. Enemies show intents as at sites. New enemy behaviour:
  "raids": walks to the nearest working building or camping survivor and strikes it. Buildings have
  hit points; at 0 they are damaged.
- If you are away, it resolves by a fixed rule: each raider damages the nearest working building from
  its beach, in order. No randomness, and the result is shown when you return.
- Winning a defence pays salvage and records deeds (`island_defended`, `survivor_protected`) in the
  journal; it gives no XP.

### 5.9 Sites for Q3
- The platform (exists; hound den source; the opening fight).
- The bell garden (exists; Dev is found here).
- The harbour (new): a ferry terminal with Maren trapped in the ticket office.
- The island claim fight (new; on the island map).
Each pays 100 XP and one practice mark the first time it is resolved. Resolving means meeting the site's
objective (all enemies down, or the survivor escorted out) and leaving by the exit. Leaving early is
allowed; the site stays unresolved and can be tried again.

### 5.10 Death
If the hero dies, the island, its buildings, its survivors and every resolved site stay. A new survivor
is created and arrives on the island at level 1. Lineage fields are reserved in the save for the later
heir screens; Q3 adds no heir UI.

### 5.11 Saves
- Save version 3. The settlement file gains an `island` section (map id, buildings with tile, health and
  state, density, survivors, day, calendar position, incursion schedule, resolved sites). The hero file
  gains cultivation ranks and unspent marks. Version 2 saves load with a fresh island and no ranks.
- A site's resolution and its reward are written in one save after the site ends; resolved site ids are
  checked before any reward, so a reload cannot pay twice.
- Write to a temporary file and rename, as today, so a failed write never replaces a good save.

### 5.12 Screens
- Hub screen: the island in the Q2 isometric view, the what's-next panel, a build mode (valid tiles
  light up; hover shows the building's effect at that tile before you pay), survivors standing at their
  beds or camp.
- Departure: choose a site from the list of known sites, see the tide route, fill the pack, go.
- The site fight: the Q2 screen, with an exit tile and the result screen.
- The incursion fight: the island map with the Q2 fight controls.

### 5.13 Details settled after the builder check (my calls)
An independent reviewer read this design as a builder would and asked eight questions. The answers:

1. **Day 0 and XP.** On day 0 the platform is an escape: reach the exit to the shore while the hounds
   live. The platform stays unresolved; resolving it later means downing the hounds, which clears the
   hound den. Day 0 pays 100 XP for the claim only. The four Q3 sites pay 400 XP in all, which is
   exactly level 5, so the class gate is reachable inside Q3.
2. **Salvage and items.** Sites have cache tiles; stepping on one takes its salvage or items. This is
   not the Artificer's in-fight scrap, which stays a fight-only resource. A won defence pays 2 salvage
   per raider downed. The island has a stockpile; the pack is filled from it each outing and anything
   unused goes back to it. Rocks, noisemakers and bandages are found in caches and made at the
   workbench. Start: 2 rocks, 1 noisemaker, 0 salvage; the claim pays 4 salvage; the three mainland
   sites hold about 13 in caches. Both gate-test layouts must be affordable by day 6.
3. **Returning to sites, and rescues.** You can go back to a resolved site: its enemies stay gone,
   its caches stay empty, and nothing pays again. Each site has one objective: the platform, all hounds
   down; the bell garden, Dev escorted to the exit (the warden is optional); the harbour, Maren escorted
   out. An escorted survivor can be hit. At 0 they cannot go on: the attempt fails, you must leave,
   and they wait at the site for another try. Site state is one record per site (resolved, caches
   taken); each survivor's state is stored on the survivor.
4. **Saves.** One JSON file with sections, as today. The island game has its own save file, separate
   from the old build's slot, with its own version number (3); the old build keeps version 2 and is
   untouched. An old version 2 save is not imported: the island game starts fresh. The `island`
   section is new code in rules/hub/, not part of the retired Settlement.
5. **How a defence ends.** You win when every raider is down. You may withdraw: the raiders still on
   the map then resolve by the away rule. If the hero dies in a defence, 5.10 applies in full. Salvage
   is paid for each raider downed either way. `island_defended` is recorded only on a win, and
   `survivor_protected` only if no survivor was hurt.
6. **Buildings in a fight.** Every building blocks walking; none blocks sight except the shelter. No
   one stands on a building; raiders strike it from an adjacent tile. A damaged building still blocks
   (it is a ruin until repaired). In TacticsFight buildings are props with hit points.
7. **Creator and death.** Q3 has no creator screen; the replacement survivor uses the same default
   build as Q2's starting hero. The island keeps the stockpile, buildings, survivors and resolved
   sites. The dead hero takes with them their pack contents, level, class, attributes, cultivation
   ranks, unspent marks and journal.
8. **Healing.** A rest day heals 2 points on every body part (3 with Dev), clears Death's Door, and
   uncripples a part once it is back above half. Nothing heals on outing days, and you may go out
   wounded. This is a hub rule; the old build's `Hero.rest()` stays as it is.

## 6. How the gate is tested
- Rules tests (headless): two scripted hub layouts (dock plus shelter, against workbench plus barricades)
  give a different next outing (route allowed on a high-tide day, pack contents) and a different
  incursion result on the same schedule.
- Reload test: resolve a site, save, reload, finish again: XP and marks are paid once.
- Determinism: the same seed and the same choices give the same 10 days, byte for byte in the save.
- Away resolution: a fixed schedule damages the expected buildings in the expected order.
- Hover coverage: every island tile, building, survivor and calendar entry has hover text (as Q2).
- Screenshots of the hub screen and a defence into docs/evidence/q3, labelled as automated captures.
- Ruairi plays a week of days and says whether the choices feel like decisions. Agents cannot judge that.

## 7. Left to the builder
Exact island layout and tile ids; HP values of buildings; the sea source's growth; harbour layout;
the Heart Warden's numbers; wording of hover text; where the panel sits on screen; file and class names
under rules/hub/ and game/iso/.

## 8. Open questions for Ruairi
1. Approve approach A (the island as a grid you build on and defend) and the tide calendar, or prefer
   one of the cheaper options.
2. Is there a real tidal island you have in mind (Lindisfarne and St Michael's Mount have tidal
   causeways), or should it stay an invented one on a recognisable coast?
3. Can survivors die in incursions later on, or only be hurt? Q3 keeps them alive.

## 9. Calls I made (check these)
- One outing per day; building is limited by salvage only.
- Defence pays salvage and deeds, never XP.
- Survivors cannot die in Q3.
- Death keeps the island and sends a fresh level 1 survivor; no heir UI yet.
- Everything in 5.13 (day 0 escape, caches, escorts, save file, defence ending, buildings block
  walking, no creator screen, rest heals 2 a part).
- Starting numbers in 5.4, 5.6 and 5.13 are first guesses for playtesting, not balance.
