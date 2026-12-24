# Architecture

How the game is put together and how to add to it. Read it before writing code in rules/ or game/, and
update it in the same pull request when the structure changes. What is built and tested lives in
docs/design/qud-parity.md and docs/STATE.md, not here.

## Shape
```
content/*.tres  -->  rules/ (no scenes, no Nodes)  -->  game/ and scenes/ (draw and take input)
                          |
                          +-->  saves (versioned JSON)
```
- `rules/` runs headless and never imports from `game/` or `scenes/`. `game/` reads results and sends
  actions; it never changes a rule or draws from a gameplay random stream.
- `content/` holds what things are. `rules/` holds how properties behave.

## The model: Caves of Qud's, not a strict ECS
| Piece | Where | What it is |
| --- | --- | --- |
| Entity | rules/world/entity.gd | Anything in the world: an id, a position and a list of parts |
| Part | rules/world/part.gd, parts/ | One trait with its own data; may handle or veto events |
| GameEvent | rules/world/game_event.gd | A message to an entity; parts see it in order, a veto stops it |
| Blueprint | blueprint_def.gd, content/blueprints | A template that inherits and overrides part values |
| Zone | rules/world/zone.gd | One map: grid, entities, clock, energy timeline, shown intents |
| World | rules/world/world.gd | Linked zones; the ones you leave freeze and catch up |
| System file | combat.gd, trade.gd, rite.gd, talk.gd | Rules that span entities, as static functions |
| Hero | rules/hero/hero.gd | Growth, journal and standing; the body is shared with its entity |

Parts hold data and small reactions to events. A strict ECS would forbid the reactions; Qud does not,
and it is the model we copy. We don't add an ECS library: its gain is speed over tens of thousands of
objects a frame, and only the active zone runs here, one turn at a time.

## Adding a thing
A new creature, item, person or place should need only a file in content/. If it needs code, the code
is a new property that other things could have too.

## Adding a building
A building is content files only: a BuildingDef in content/buildings/ (cost, placement, beds, heals and
heal_reach, job, and a footprint: rows of `#` timber wall, `+` doorway, `.` floor, one `core` letter and
letters mapped in `pieces` to furniture blueprints), a blueprint for the core with a Building part and one
for each piece with a BuildingPiece part. ContentDB checks the footprint on load. Rules in
`rules/world/buildings.gd` (footprints, turning, placing, paying, taking down), `hub.gd` (beds,
residents, dawn work) and `healing.gd` (the infirmary's faster healing) read those properties; none
names a building.

## Generated histories
`rules/history/` makes the world's past once per game from the "history" stream: `naming_language.gd`
(names), `history_sim.gd` (the simulation; one function per event kind), `history_writer.gd` (texts,
with the slots each kind may use), `history.gd` (the saved result). Content in content/history:
`history.tres` (sounds, meanings, site and artifact kinds, temperaments, epithets) and one
HistoryTextDef per event key in texts/. ContentDB refuses an empty list, an unknown slot or a missing
text. A new event kind needs a function in the sim, its key in HistoryWriter.SLOTS and a text file.
`rules/world/lore.gd` brings the history into play (examine, the relic, the journal list); World
gives every zone its history (`dress_zone`).

## Classes and the path (Q8.1)
- A deed the hero earns (credit "player") lands in the zone's DeedLog. After each hero action,
  `PathFeed.observe` (rules/progression/path_feed.gd) matches it against content/path rules and
  notes it on `Hero.journal` once per key. Class requirements (`ClassDef.requirements`) read only
  that journal, through `ClassRules.check`.
- `Hero.class_offers` lists the gate's classes; `World.choose_class` takes one and refreshes the
  hero's SystemPowers (actions, passives, maxima).
- Class actions live in rules/world/class_powers.gd; zone.gd only routes them. Passives are effect
  tags on the class (`mark_range:2`, `exposed_pv:1`) that SystemPowers, Combat, Lightning and
  Light read through `Hero.mod`; no code names a class.
- `Zone.means` says how a hurt is being dealt ("strike", "power:mark", "lightning", "fire"); a
  system that sets it saves the old value and puts it back. The killed deed carries it.
- Spoiled blows (a shown attack on the hero that never lands) are recorded by rules/world/spoils.gd.
- To add a class: a ClassDef file, any new path rule it needs, and (only if it brings a new
  action) a case in ClassPowers.

## Adding a system
1. Name the Qud behaviour it copies (docs/research/caves-of-qud-deep-dive.md) and its parity row.
2. List the systems it should meet (water, fire, light, noise, wounds, factions, the hub) in the plan.
3. Give it its own file in `rules/world/`. `zone.gd` only calls it: from `act`, from `turn_tick` or from
   an event. Per-object data goes in a part.
4. Write each rule about a property ("conductive", "flammable", "weighs more than 5"), never about a
   named creature, item or place.
5. Test it alone, then test at least one meeting with an existing system that has no code of its own.
6. Test that it saves and loads to the same bytes, and that the last milestone's save still loads.

## Known debt
Fix each one when a milestone next works on that file, in its own commit with the tests still green.
- `zones.gd` holds maps, links, people, goods and schedules as constants, and Church Bay has its own
  function. They belong in content/ as Resources. Do this before adding more places or people.
- `factions.gd` holds faction names and relations as constants. They belong in content/ too.
  `zone.gd` also bars the "beasts" faction by name from hearts; that should be a property.
- `zone.gd` is over 1,200 lines and mixes throwing, shooting, planning and the timeline. Move a group
  of rules out when you next change it; don't add new rules to it.
