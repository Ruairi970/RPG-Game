# Q7 The hub: building at Brockley. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan
> task-by-task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Make the place of power you claimed at Brockley a hub you build up from what you carry
home. Buildings go on the zone's own tiles (no build screen, no mode). Each one unlocks a new thing,
never a bigger number. Where you put a building matters. Islanders you bring home can live in it and
work it. Two different layouts send you out next time with different things.

**Why now:** Ruairi, 2026-12-23 21:45: "Continue" (after the Q6 report, which said Q7 waits for his
go-ahead). His earlier calls on the hub: 2026-12-20 02:27 (the island is a grid map like anywhere
else; base building from Loop Hero's camp and city builders; no regular raids), 00:22 (the hub is an
island near the mainland), 10:02 (the place of power is Brockley), and 2026-12-20 (followers only when
the player asks).

**Architecture:**
- Building is Cataclysm's construction on Qud's world: you stand beside an open tile with the
  materials and build there, and it takes time. A building is an entity from a blueprint with a
  `Building` part, saved like any other entity.
- One system per file: `rules/world/buildings.gd` (placement, cost, building, unlocks),
  `rules/world/hub.gd` (beds, sleep, who lives and works where, each dawn's work). zone.gd only routes.
- Building kinds are `BuildingDef` Resources in `content/buildings/`, validated on load. Rules act on
  their properties (beds, holds, station, needs_glow, beside, worked_job), never on a building's name.
- Sleep uses the zone's existing catch-up: the night passes the way a frozen zone's time passes.

**Tech stack:** Godot 4.7.1, typed GDScript, GdUnit4 6.2.3, `GODOT_BIN=... scripts/test.sh`.

**Spec:**
- docs/design/hub.md and docs/superpowers/specs/2026-12-20-island-hub-design.md (revision 3, the
  Rathlin setting), and revision 2's sections 5.4 and 5.5 (git 1769be6): Loop Hero unlocks,
  city-builder placement (the glow, neighbours, beds within reach), workers.
- docs/design/milestones.md, the Q7 row. Its gate: two different layouts change the next trip out.

## Which Qud and Cataclysm systems this touches (to tell Ruairi)
| System | Q7 | Note |
| --- | --- | --- |
| Base building | Different on purpose | Qud has no base building. Ruairi asked for Loop Hero's camp on a city-builder map. |
| Construction on tiles (Cataclysm) | In, small | Pick a building, stand beside the tile, spend the materials, it takes time. |
| Sleep | In | Qud lets you sleep anywhere. Here you sleep in a bed you built, the night passes, and you heal. |
| Followers living somewhere | Different on purpose | Qud companions only follow. Here someone who follows you can move into a bed you built and work there. |
| Salvage from the world | In | Things lying in the world (driftwood, a broken fence, a stove-in boat) can be taken apart for timber, cloth and scrap. |
| Cultivation at the heart | Not yet (Q8) | The hub boosting cultivation waits for cultivation itself (the LitRPG milestone). |

## Design calls (mine; Ruairi can overrule any of them)
1. **Where you can build.** Only in a zone whose heart you claimed (Brockley now), on open ground,
   one building to a tile. Every Q7 building is one tile, so placement rules stay readable.
   [diff] Revision 2 had 2x1 and 2x2 footprints.
2. **How you build.** Press K. A panel lists every building with its cost and what it unlocks; ones
   you can't afford say why. Pick one, then click an open tile beside you. Pointing at a tile first
   shows exactly what would happen: the cost, the rules the tile meets or misses, and what it unlocks.
   Building takes the action's turns (shown). Materials come from your pack first, then from your own
   stockpiles in the zone. Taking a building down (X on it) gives back half its materials, rounded down.
3. **The glow.** Tiles within 3 steps of the heart are in its glow, drawn on the ground. The
   infirmary must stand in it. The glow is small on purpose: it is the good ground you fight over
   in your own layout.
4. **Buildings and what they unlock (Q7 set):**

   | Building | Cost | Unlocks | Placement rule |
   | --- | --- | --- | --- |
   | Shelter | 3 timber, 1 cloth | 2 beds. You can sleep in it; an islander can live in it | Anywhere in the zone |
   | Stockpile | 2 timber | A chest that is yours: building costs and workers draw on it | Anywhere |
   | Workbench | 2 timber, 1 scrap iron | Beside it you can make arrows and a spear. A worker makes one torch each dawn from the stockpile | Anywhere |
   | Forge | 2 scrap iron, 1 timber, 1 leather | Beside it you can give a blade the sharp mod without a whetstone. Beside a workbench too, you can make a pick | Not in the glow (smoke and noise) |
   | Infirmary | 2 cloth, 1 timber | Sleeping in a shelter within 2 steps of it heals every part fully and closes bleeding. With a worker, a crippled part heals too | In the glow |

5. **Sleep.** Click a shelter beside you with a bed free for you. With nothing hostile in sight, the
   night passes to 06:00 (if it is before 06:00, to that morning; otherwise the next one). Sleep heals
   2 on every part, more with an infirmary (call 4). The world catches up as a frozen zone does: people
   go to where their day puts them, torches burn down, fires cool. You can't sleep in daylight
   before 18:00 (it says why). [diff] Qud has no beds; you rest anywhere.
6. **Islanders who live and work at the hub (city-builder half).** Bring an islander to the hub by
   asking them to follow you (Q4). There, talk offers "Live here: take a bed in the shelter" when a
   bed is free. They then live there: home is the bed, and their day is a schedule the hub writes
   from where things stand (work from 08:00 to 18:00, home after). Talk then offers "Work the
   workbench" (and so on) for any worked building within 6 steps of their bed. A building too far
   from their bed says so. Asking them to follow you again or to go home ends it. They can still be
   hurt and can die; their bed stays empty.
7. **Each dawn's work.** At 06:00 each day, every worked building does its job once, using its
   stockpile: the workbench makes a torch from 1 cloth and 1 timber; the infirmary's worker makes
   crippled parts heal in the next sleep. A job that lacks materials does nothing and says why when
   you point at the building. This runs during sleep and during a frozen zone's catch-up alike.
8. **Materials in the world.** Driftwood on the Church Bay shore, a broken fence at Brockley and a
   stove-in boat at the East Lighthouse can be taken apart (stand beside, then the pack's Take apart
   line, or X then click). Each gives fixed materials once. No respawn in Q7.
9. **The Q7 gate in play.** Layout A: shelter and infirmary together in the glow, a stockpile, a
   workbench with Cathal working it near his bed. Layout B: the workbench placed more than 6 steps
   from any bed, the infirmary missing. After one night, layout A sends you out healed fully with a
   new torch; layout B sends you out still hurt, with no torch.

## Pre-mortem (`/thinking-pre-mortem`, inline)
"Q7 shipped and failed. Why?"
1. **Sleep broke the world.** Catch-up teleports people and skips fights. Guard: no sleep with a
   hostile in sight; the gate test sleeps beside the ram's day path and checks nobody dies in a skip.
2. **People got stuck between zones.** A follower who moves in keeps their Church Bay schedule tiles.
   Guard: moving in replaces the schedule with hub tiles; a test walks them in and checks their day.
3. **Frozen hubs never worked.** If dawn's work only runs while you stand there, leaving Brockley
   stops it. Guard: dawn work counts the dawns passed in catch-up; tested.
4. **Old saves.** A Q6 save at Brockley must load. Guard: the save upgrade (built_for) places the new
   salvage; a Q6 save fixture loads.
5. **Unreadable placement.** Players can't tell why a tile is refused. Guard: hover says every rule
   met or missed before you pay; a view test reads it.
6. **Scope.** Five buildings, tiers, a lookout, a jetty, cultivation. Cut tiers, the lookout and the
   jetty (rev 2) to Not yet; cultivation waits for Q8.

## Scope check (`/scope-guardian-scope-check`, inline)
- Pillar 4 (the hub is a decision): every building's value depends on where it stands (glow, beside,
  bed reach). Yes.
- Pillar 1 (earned): buildings are recorded deeds ("built"); materials come from what you carried.
- Pillar 5 (readable): placement and work explain themselves on hover.
- Cut to Not yet: tiers, the lookout, the jetty, raids (non-goal), cultivation at the heart (Q8).
- Verdict: in scope. Known debt from docs/ARCHITECTURE.md (zones.gd tables) is not grown: Q7 adds no
  places or people; the salvage placements use the existing HIDDEN-style table with `since: 7`.

## Global constraints
- Deterministic: no rolls. Systemic: rules read BuildingDef properties, never building or person ids.
- zone.gd only routes; new rules go in buildings.gd and hub.gd. No placeholders.
- Saves: buildings are entities; hub state lives in parts. Q6 saves load (fixture written by the Q6
  build). Never overwrite a good save with a failed write.
- Every refusal has a reason the view can say in words. Every unlock is shown before you pay.

## Review focus (each has a test in its owning task)
1. Building on a tile someone stands on, or on the heart itself: refused with a reason.
2. Paying from pack and stockpile together, with a stack split between them.
3. Sleeping when an islander's schedule puts them on the tile you sleep beside.
4. Dawn work in a frozen hub over several days, and with missing materials.
5. An islander who lives at the hub dies, or is asked to follow you away: the bed frees, the job stops.

---

### Task 1: Building kinds and building on a tile
**Files:** create rules/world/building_def.gd, rules/world/buildings.gd, rules/world/parts/building.gd,
content/buildings/*.tres, content/blueprints/{shelter,stockpile,workbench,forge,infirmary}.tres;
modify rules/content_db.gd (load and validate), rules/world/zone.gd (route "build" and "take_down").
**Test:** test/rules/buildings_test.gd.
- Produces: `Buildings.preview(zone, builder, def_id, at) -> {ok, reason, cost, missing, rules, unlocks}`,
  `Buildings.build(zone, builder, def_id, at) -> String` (reason or ""), `Buildings.in_glow(zone, p)`,
  `Buildings.owned_by(zone, eid) -> Array[Entity]`, `Buildings.pay(zone, builder, needs) -> bool`.
- Tests: build a shelter beside you in Brockley after claiming; refusals not_your_place (Church Bay),
  occupied, on_the_heart, needs_glow (infirmary outside), not_in_glow (forge inside), lacks_materials
  (with what is missing); paying from pack then stockpile; take down returns half; deed "built";
  save and load keep the building.

### Task 2: Salvage in the world
**Files:** modify rules/world/crafting.gd (take apart a thing beside you that has a Yield and can't be
carried), rules/world/zones.gd (placements with `since: 7`), content/blueprints/{driftwood,
broken_fence,stove_in_boat}.tres. **Test:** test/rules/salvage_test.gd.
- Tests: take apart driftwood beside you gives timber; a thing two tiles away is out_of_reach; it is
  gone after; a Q6 save gains the salvage once.

### Task 3: Stations unlock recipes
**Files:** modify rules/world/recipe_def.gd (`station`, `beside`), rules/world/crafting.gd,
content/recipes/{arrows,spear,pick}.tres, content/recipes/sharp.tres (anyone beside a forge).
**Test:** test/rules/stations_test.gd.
- Tests: arrows only beside a workbench (reason "needs a workbench beside you"); the pick only beside a
  forge that stands beside a workbench; sharp without a whetstone beside a forge.

### Task 4: Beds and sleep
**Files:** create rules/world/hub.gd, rules/world/parts/bed.gd; modify zone.gd (route "sleep").
**Test:** test/rules/sleep_test.gd.
- Produces: `Hub.sleep(zone, sleeper, shelter_id) -> String`, `Hub.next_morning(zone) -> int`.
- Tests: sleep at 22:00 wakes at 06:00 and heals 2 a part; refused in daylight before 18:00, with a
  hostile in sight, with no free bed; beside an infirmary heals fully and closes bleeding; nobody
  dies in the skip; torches burn down through the night.

### Task 5: Islanders live and work at the hub
**Files:** modify rules/world/talk.gd (options), rules/world/hub.gd, rules/world/parts/bed.gd.
**Test:** test/rules/hub_people_test.gd.
- Tests: a follower offered "Live here" only with a free bed; living there rewrites their schedule to
  hub tiles; "Work the workbench" only within 6 steps of their bed (else the reason); following you
  again frees the bed; their death frees the bed and stops the job.

### Task 6: Each dawn's work
**Files:** modify rules/world/hub.gd; zone.gd `_turn_tick` / catch_up call Hub.dawn.
**Test:** test/rules/dawn_work_test.gd.
- Tests: a worked workbench turns 1 cloth and 1 timber in the stockpile into a torch at 06:00; three
  dawns in a frozen hub make three torches if the materials last, then stop; missing materials do
  nothing and the building says why; an infirmary worker heals a crippled part in the next sleep.

### Task 7: The view, the gate, captures, docs, review and play-test
**Files:** modify game/iso/iso_zone_view.gd (K build panel, glow drawn, building hover, sleep click,
talk lines), test/game/iso_view_test.gd; create test/rules/q7_gate_test.gd; docs (STATE, parity,
milestones, decisions, ARCHITECTURE "Adding a building"); captures in docs/evidence/q7.
- Gate test: the two layouts of design call 9 from one save; after one night, layout A has a torch and
  full health, layout B neither, with no rule naming a building or person.
- Then: one whole-branch review (agent consult 1 of 4), fix Critical and Important test-first, the
  scope report, the PR, and a play-through by a worker in the real window (Ruairi 2026-12-23).
