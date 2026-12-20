# Design: Qud bones (revision 4; replaces the Q3 plan)

Status: for Ruairi's approval (2026-12-20). Nothing in this document is built yet.
This revision replaces revision 3 of docs/superpowers/specs/2026-12-20-island-hub-design.md as the plan
for the next milestones. That file stays as the record of the Rathlin setting, the tone, and the hub
ideas that come later. Research behind this revision is in docs/research/caves-of-qud-deep-dive.md,
written by a research worker with sources cited.

## 1. What Ruairi asked for (2026-12-20, his words)
- 02:54 "phones and engines died for the same reason as in path of dragons, combustion, electricity,
  and explosions are all far less effective to the point where they are barely functioning, meaning
  magic and people's connection to the system and their class is the main way forward."
- 02:54 "islanders can follow you, but only if you choose to ask them, and party combat may be a
  feature for later but it is not a focus for now."
- 02:54 "this game should functionally be very similar to caves of Qud, and if the scope was less
  expansive and there was less deviation, it could have been a mod overhaul"
- 02:54 "There should not be planned fights beyond a tutorial or introductory quest, the story should
  be optional like caves of Qud and any railroading is not what I want."
- 02:56 "Keep the art direction separate from caves of Qud though", the less cartoony Octopath-like
  2.5D style he set before.
- 02:54 "I'm not sure what the place of power is." That stays open (section 9).

## 2. The rule for every system from now on
Take Caves of Qud's functionality unless one of our own deliberate differences applies:
| Deliberate difference | Why |
| --- | --- |
| No dice: every hit and every outcome is computed, and every creature shows what it will do next | Pillar 3; it also fixes the main complaint in Qud's 1.0 reviews, that you can't tell what happened in the last round |
| Hand-built zones, for now | CLAUDE.md non-goal (procedural layouts) |
| Wounds on each body part, not one shared HP pool | Pillar 3, and Cataclysm |
| LitRPG growth: attributes, deed-earned classes, cultivation, milestone powers | Ruairi's progression brief |
| A gentle first hour; hover explains everything | Pillar 5 |
| HD-2D isometric look | Ruairi 02:56; the look is not Qud's |
| Technology barely works; magic and the System do | Ruairi 02:54 |
| Real places: Rathlin and the Antrim coast | Ruairi 02:35 |
Anything else that differs from Qud needs a reason written down in docs/decisions.md.

## 3. Systems, Qud verdict by verdict (summary of the research table)
- **World:** linked zones and a world map you enter from an open edge when no enemy is in view, with
  travel time by terrain. Zones are about 32 by 20 tiles; Qud's 80 by 25 is too wide to read in the
  isometric view. Zones persist; unvisited ones freeze and catch up on return. Getting lost is
  deferred (it is random).
- **Time:** Qud's energy model. Quickness and move speed are separate; most actions cost 1000; unused
  energy carries over. There is no ±10% jitter and the tie-break is fixed, so shown intents stay exact.
  The Q1 timeline becomes this.
- **Combat:** no to-hit roll. You dodge by stepping out of a shown attack, and helpless targets (stuck,
  prone, overburdened) can't. Armour works like Qud's penetration, but as a fixed count: the weapon's
  penetration against the armour of the part hit gives how many times its damage lands, shown on
  hover. Crits happen under stated conditions (flanked, unaware, prone). Weapon classes keep their
  riders: blades bleed, axes sever, cudgels daze. Missiles fly an exact line and hit the first thing in
  the way. Anything can be thrown, onto an exact tile.
- **Bodies:** Qud's anatomy data (part types, slots, natural weapons, which parts can be severed) on
  top of our per-part wounds. Any creature shape works: seals get flippers, hounds get four legs.
- **Creation and growth:** origins and aspects play the role of Qud's calling or caste; point-buy
  attributes; skills grow by use, with Qud's tree shape and trainers. Mutations become powers earned
  by deeds at milestone levels. Cybernetics are dropped (technology fails); System runes bound to body
  parts may replace them later.
- **NPCs:** a small goal stack (schedule, move to, attack, flee, use item, follow) whose top step is the
  shown intent. Hostility comes from Qud's faction and temperament table. Opinions carry reasons and
  durations and feed the deed journal ("Cathal dislikes you: you took his catch").
- **Followers:** you ask through conversation, and they agree depending on their attitude and wants.
  They take Qud's orders: attack, go to, stay, and equip what you give them. Party combat isn't a focus;
  followers use the same AI as everyone.
- **Talk and trade:** conversations are data, and a base conversation adds trade, give, ask and ask to
  follow to every NPC. A bond rite plays the part of Qud's water ritual. Secrets and journal notes can
  be traded once each. Currency is a physical item; its name is open, and salt or a System token are
  candidates. Prices follow presence and attitude, and hover shows why.
- **Story:** optional. Only the introduction is guided: escape Ballycastle harbour and cross to
  Rathlin. Everything after it is an offer, from people who can die, with steps you can skip and more
  than one way through. There are no planned fights after the introduction; creatures live where they
  live.
- **Materials and interactions:** liquids (pour, pool, coat, mix a few), temperature and fire,
  lightning as reliable System magic that arcs through water and metal, gas spreading by a fixed rule,
  light and dark, destructible and diggable walls, deterministic search, salvage into materials,
  recipes learned from people or by taking things apart, and item mods. Cooking comes later.
- **Engine:** Qud's architecture. An entity is a bag of parts built from blueprints with inheritance
  and talks through events. A part can veto an action. Effects are parts with flags. This replaces the
  Q1 TacticsActor and TacticsFight classes (section 5).
- **Death:** the hero's death is permanent; the world persists and the bloodline carries on.

## 4. Growth: where experience comes from (Ruairi decides)
CLAUDE.md says "levels come from resolved sites, 100 XP each". With no planned fights and an optional
story, sites are no longer the right source. Qud pays XP for kills (scaled by how strong the creature
is compared to you), for quests and for discoveries. The options are on a decision card; the
recommendation is Qud's mix with our anti-farming rules. Under that mix:
- creatures pay by their tier against your level, and nothing at all once they are far below you;
- quests pay when completed, by any route;
- the first visit to a named place pays;
- a discovered secret pays once.
The class gate, milestone levels and the level cap (12) stay as they are.

## 5. The engine change (Bones 1, the first build)
- `Entity` (RefCounted): id, blueprint id, parts and effects. Rules objects are never Nodes.
- `Part`: wants(event) and handle(event); returning false vetoes; to_dict and from_dict. The first
  parts are:
  - Render, Description, Physics (weight, solid, temperature, flammable, conductive, dampened);
  - Body, Brain, Faction, Inventory, MeleeWeapon, Armor, Thrown, LightSource, Door;
  - Conversation and Schedule, which come in Bones 2.
- `BlueprintDef` Resources with stable ids and inheritance, resolved and validated at load. Tests
  fail on unknown parts or ids.
- `GameEvent`: an id plus a payload, with typed subclasses for hot paths. Dispatch runs in a fixed
  part order, then effects, then cascades to equipment and inventory. No Godot signals in the rules.
- `Zone`: cells holding entity ids, zone parts (light, ambient temperature) and the energy timeline.
  Only the active zone ticks.
- Porting: the Q1 grid, line of sight and paths stay. TacticsActor and TacticsFight become entities and
  the zone timeline. The rail hounds, the seal bull, rocks, the noisemaker and the foghorn become
  blueprints. The Q1 tests are kept and rewritten against the new core, and all must pass before
  anything new is added.

## 6. Proposed milestones (replaces Q3 to Q6 in docs/design/milestones.md)
| Milestone | Goal | Playable test |
| --- | --- | --- |
| Q3 Bones 1: entities and one living zone | The engine in section 5. Church Bay as one hand-built zone: an islander on a schedule, a beast, the energy timeline, a goal stack with shown intents, the fixed penetration rule against per-part armour, throwing anything | Walk Church Bay. An islander follows their day. A beast comes; the islander flees; you throw a rock; every number shows on hover. Save and load match byte for byte |
| Q4 Bones 2: many zones, factions and talk | Zone edges and the world map (Ballycastle harbour and seafront, the Sound, Church Bay, the East Lighthouse, the place of power), frozen zones that catch up, factions and opinions, conversations, trade, asking someone to follow, the introduction quest | Escape the harbour, cross, anger one islander and see their faction shift, trade, kill an NPC and see it remembered across zones and saves, ask one to follow and give them a spear |
| Q5 Bones 3: materials and interactions | Liquids, temperature and fire, lightning magic through water, destructible walls, light and night, containers and weight, salvage, one learned recipe, item mods | Three unscripted ways past the seal bull: fire (oil and a torch), lightning (wet rocks) and talk or luring |
| Q6 The hub | Revision 2 of the island design, now on the entity engine: building on tiles, Loop Hero unlocks, city-builder placement, islanders' jobs, cultivation at the place of power | Two different layouts change the next trip out |
| Q7 LitRPG depth | Classes on the grid, origin and bloodline verbs, mutations as earned powers, specialisation and evolution | Two survivors from the same start reach different classes through play |
| Q8 Look, sound and first hour | HD-2D art (less cartoony, Octopath-like), audio, onboarding, accessibility, outside playtests | A newcomer finishes the first hour without help |
Each milestone still stops for Ruairi before the next one starts.

## 7. Goals and anti-goals for Q3 (Bones 1)
Goals:
- the engine is in place and every Q1 test still passes on it;
- one living zone;
- every number explained on hover;
- byte-identical replays and saves.

Anti-goals:
- a planned fight;
- a mode switch;
- a Node-based rules object;
- a random roll that the player can't see coming.

## 8. Risks
- **The engine rewrite stalls the visible game.** Mitigation: port first, keep every Q1 test green,
  and keep the iso screen running on the new core before adding anything.
- **Event dispatch gets slow.** Mitigation: cache which parts want which events per entity; profile
  only if a zone ticks slowly.
- **A "Qud clone" loses what makes ours ours.** Mitigation: section 2 lists the deliberate differences.
  Every other difference needs a written reason.

## 9. Open questions for Ruairi
1. Where experience comes from (decision card).
2. The place of power: see the list in docs/design/hub.md once candidates are written. Until then the
   heart is a placeholder at Brockley; it does not block Q3.
3. The name of the currency: salt, a System token, or something else.
