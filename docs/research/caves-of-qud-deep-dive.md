# Caves of Qud: a functional deep dive for the Rathlin project

Researched 2026-12-20 with web search and fetch. This covers Caves of Qud 1.0 (Freehold Games, released
5 December 2024; early access from 2015, development from 2007:
[Wikipedia](https://en.wikipedia.org/wiki/Caves_of_Qud)). Most numbers come from the community wiki
(wiki.cavesofqud.com), which is versioned by patch and sometimes out of date. Where a page did not
cover something, or I could not confirm it, the text says so. **[Unconfirmed]** marks claims from my
general knowledge that I could not tie to a source; treat them as hypotheses to check in the game.

Our deliberate differences from Qud (set by Ruairi): deterministic combat with no hit rolls and shown
enemy intents; hand-built zones; a gentle first hour; LitRPG growth (deed-earned classes, cultivation,
levels); a medieval-fantasy System world where technology barely works. Everything else should follow
Qud closely, with optional story and no railroading.

---

## 1. World structure

**Cells, zones, parasangs, worlds.**
- A zone is one screen: "an 80 x 25 rectangular grid of cells". Objects usually occupy one cell. A
  world is a set of zones; the main one is JoppaWorld, and others include Tzimtzlum, the Thin World and
  "Interior" (vehicle interiors).
  ([Modding: Zones and Worlds](https://wiki.cavesofqud.com/wiki/Modding:Intro_-_Zones_and_Worlds))
- A parasang is a 3 x 3 grid of zones, and each world-map tile is one parasang (same source).
- The world map is 80 parasangs wide and 25 tall, so the map itself is an 80 x 25 grid
  ([Map](https://wiki.cavesofqud.com/wiki/Map)). The surface is therefore 240 x 75 zones.
- Zone IDs take the form World.ParasangX.ParasangY.ZoneX.ZoneY.Depth. The modding example
  `goto:ZBWorld.40.12.1.1.10` uses depth 10 for a surface zone (same modding page). That 10 means the
  surface and larger numbers go deeper is my reading of the example **[Unconfirmed]**.

**Zone transitions.**
- You walk off a zone edge into the neighbouring zone of the same parasang, or into the next parasang.
  Stairs and holes link depths.
- From any surface zone, "Move Up" lifts you to the world map; "Move Down" drops you into the zone you
  stand over. You cannot ascend while hostiles are nearby ([Map](https://wiki.cavesofqud.com/wiki/Map)).

**World-map travel and getting lost.**
- Travel costs in-game time by terrain: flower fields 300 turns, salt marsh 375, hills 450, jungle and
  ruins 600, rivers 750, deep jungle 900 ([Map](https://wiki.cavesofqud.com/wiki/Map)).
- Each world-map move has a 12% chance of getting you lost (10% in the salt dunes). When lost, you are
  dropped into the zone you were crossing and cannot use the world map until you regain your bearings:
  by talking to a humanoid, or by a chance on entering each new zone. The Wayfaring skills, flight,
  compass bracelets and nav mods reduce the chance, and the reductions stack (same source).
- Design read: getting lost turns the map from fast travel into exploration. It forces you to walk
  real zones, where encounters happen.

**Depth (strata).**
- Any zone can be descended "many, many layers"
  ([Map](https://wiki.cavesofqud.com/wiki/Map)).
- Difficulty is a zone tier from 1 to 8. The parasang's surface tier (0-5, from terrain: hills 2,
  mountains 4) is unchanged for depths 1-4, then rises by floor(depth/5)
  ([Zone tier](https://wiki.cavesofqud.com/wiki/Zone_tier)).
- Zone tier sets creature levels and chest loot tiers. Loot tables have a small chance to roll one
  tier higher, and that can chain. Most biomes have their own spawn tables for the surface and the
  first five levels down; below that, tier drives generation (same source).

**Fixed and generated content.**
- Fixed every game: the overall map layout, rivers, biomes and story locations such as Grit Gate and
  Bethesda Susa.
- Random every game: villages (including the starting village), ruins, historic sites and lairs
  ([Map](https://wiki.cavesofqud.com/wiki/Map)).
- Bucklew: a "static backbone" carries the deep worldbuilding and lore, while dungeons, wilderness and
  some history are fresh each game
  ([Game Developer, 2022](https://www.gamedeveloper.com/design/tapping-into-the-potential-of-procedural-generation-in-caves-of-qud)).
- He also says "We have very few explicitly handcrafted areas." Joppa, the start town, "is completely
  handcrafted, we know everything that happens there and where every box is going to be"
  ([SE Daily transcript](https://softwareengineeringdaily.com/wp-content/uploads/2025/01/SED1801-Caves-of-Qud.txt)).
- Building blocks: static maps are `.rpm` files (for example YdFreehold.rpm); zone builders are C#
  generators; zone templates add encounters after a zone is built; map chunks can be placed into a
  generated zone ([Modding: Zones and Worlds](https://wiki.cavesofqud.com/wiki/Modding:Intro_-_Zones_and_Worlds)).

**Zone persistence and freezing.**
- Zones persist: what you kill, drop or dig stays.
- The engine "freezes" zones you are not in and "thaws" them when you come back. The public bug
  tracker has issues titled "the zone cache for frozen zones" and "ZoneManager ThawZone". One report
  says the frozen-zone cache is saved apart from the character save, so a crash could desync the two
  ([issue 1629](https://bitbucket.org/bbucklew/cavesofqud-public-issue-tracker/issues/1629/beta-bugs-the-zone-cache-for-frozen-zones);
  [issue 6339](https://bitbucket.org/bbucklew/cavesofqud-public-issue-tracker/issues/6339/bugs-reproducible-zonemanager-thawzone)).
- I could not find a primary source for exactly when a zone freezes, how many stay live, or what
  catch-up runs on thaw. My understanding is that a few recent zones stay in memory, the rest are
  serialized, and frozen zones do not simulate **[Unconfirmed]**.
- A community mod tracker has an issue titled "Cleared zones never repopulate wildlife"
  ([GitHub issue 951](https://github.com/vixygrey/qud-expanded-community-edition/issues/951); title only,
  the page did not load because of a fetch limit).
- Our design should choose its own rule. The draft spec's "frozen, catch up from schedules" is a
  reasonable improvement on Qud.

## 2. Time and turns

- **Quickness (QN)** is a stat, 100 for the player and most creatures. Each turn a creature gains
  action points equal to 10 x QN, and most actions cost 1000. Unspent points carry over: at QN 125 you
  bank 250 a turn and get a second action every fourth turn ([Quickness](https://wiki.cavesofqud.com/wiki/QN)).
- **Move speed (MS)** is a separate stat (base 100). One step costs 100000 / MS, so MS 200 gives two
  steps a turn at QN 100, and moves per turn = QN x MS / 10000. MS is capped at 2000.
  - Modifiers: Multiple Legs +20 per level, Prone -80, swimming in 2000+ dram pools -50%, wading in
    200-2000 drams -20% ([Move speed](https://wiki.cavesofqud.com/wiki/Movespeed)).
- **Action costs.** A standard action costs 1000, and directing a companion costs 100, "one segment".
  **All action costs vary randomly by up to ±10%** ([Action cost](https://wiki.cavesofqud.com/wiki/Action_cost)).
  - Sprinting cuts move cost by 50%. Swimming adds +500 per move, which the Swimming skill halves.
  - Short Blade Expertise makes short-blade bump attacks 25% cheaper (same source).
  - Free actions (look, Juke) cost 0 ([Quickness](https://wiki.cavesofqud.com/wiki/QN)).
- **Shared timeline.** Player and NPCs draw from the same energy model, and a "turn" is a world tick
  made of segments. The exact scheduler order (segment loop, tie-breaks) is not documented on the wiki
  pages I could reach **[Unconfirmed]**.
- **Waiting and resting.** Wait one turn, wait N turns, and "rest until healed" (the backtick key)
  ([Ten Things](https://wiki.cavesofqud.com/wiki/Ten_Things_You_Should_Do_When_You_Start_to_Play)).
  Resting is interrupted when a hostile comes into view **[Unconfirmed, standard roguelike behaviour]**.
- **For us.** Keep the energy model: integer action points, separate QN and MS, actions with costs,
  and carry-over. It is deterministic and readable. Drop the ±10% jitter (it breaks shown intents), and
  use a stable tie-break (a fixed actor order, or initiative by ID) so replays are identical.

## 3. Combat model

Qud is roll-heavy at every layer. For each layer: what Qud does, then what a deterministic version
must keep.

**3.1 To-hit vs DV.**
- Melee accuracy is 1d20 + Agility modifier + weapon to-hit, and it hits if the total beats the
  target's DV ([Melee](https://wiki.cavesofqud.com/wiki/Melee_Combat)).
- DV = 6 + equipment, mutation and implant DV + the AGI modifier
  ([DV](https://wiki.cavesofqud.com/wiki/DV)).
- Armour and shields cost DV: plate -4, fullerite plate -6, steel shield -2.
- Stuck, immobile or overburdened targets drop to DV -10 for melee and -100 for missiles.
- **Deterministic version must keep:** evasion as its own axis from armour (the light-vs-heavy trade),
  and a big "helpless target" bonus.
  - Proposal: DV becomes a dodge budget. A fixed share of incoming attacks is dodged per round, or an
    attack is dodged if the attacker's accuracy is below DV.
  - Better for us: an attack that is shown can be avoided by moving out of its area, and DV becomes
    "how many tiles of reaction" or "first hit each round is glancing".
  - Being stuck, prone or overburdened removes the dodge entirely. That preserves the tactic of
    pinning before striking.

**3.2 Penetration vs AV.**
- Each attack rolls "triplets" of 1d10-2 (exploding on 8), plus PV, against AV. One success in a
  triplet means one penetration. If all three succeed, PV drops by 2 and another triplet is rolled.
  Weapon damage is rolled once per penetration; no penetration, no damage
  ([Melee](https://wiki.cavesofqud.com/wiki/Melee_Combat); [PV](https://wiki.cavesofqud.com/wiki/PV)).
- Melee PV is the weapon's PV plus the Strength modifier, capped by the weapon (+1 when two-handed).
  - +1 for sharp weapons, +4 against sleeping targets, +1 per extra swarmer around the target.
  - Vibro weapons use the defender's AV as their base.
- At PV = AV the average is about 0.82 penetrations. At +2 it is about 1.11, and at +4 about 1.56
  ([PV](https://wiki.cavesofqud.com/wiki/PV)).
- **Must keep:** armour gates damage by *count of penetrations*, not by subtraction, and the
  weapon's Strength cap makes "strong enough for this weapon" real.
- Deterministic form: penetrations = clamp(1 + floor((PV - AV) / 2), 0, max). PV below AV does
  nothing; each 2 points above adds one more damage instance.
  - Show the number on hover ("This spear will get through 2 times against that hide").
  - Keep fixed damage per penetration.
  - Body parts with their own AV map neatly onto this: aim at the unarmoured arm.

**3.3 Damage and critical hits.**
- A natural 20 is a crit (5%): it always hits and gets +1 PV, and for the player it adds a guaranteed
  extra penetration ([Critical hit](https://wiki.cavesofqud.com/wiki/Critical_hit)).
- Missile crits give +2 PV but do not guarantee a hit.
- Weapon classes have crit riders: long blades +2 penetration, short blades cause bleeding, axes
  cleave armour, cudgels daze (same source).
- **Must keep:** weapon classes feel different through their riders.
- Deterministic form: crits become *conditional*, never random. A crit triggers on a stated condition
  (target flanked, prone, unaware, struck in a named weak part, the third hit in a combo), and the
  weapon-class rider fires then. This fits "every power enables a tactic".

**3.4 Melee extras.**
- The primary hand always attacks on a bump. Each offhand weapon has a 15% base chance to also
  attack; horns and stingers 20% ([Melee](https://wiki.cavesofqud.com/wiki/Melee_Combat)).
- Deterministic form: the offhand attacks every Nth turn or under a condition, and the intent display
  shows it.

**3.5 Missile weapons.**
- A shot's angle error = weapon variance (uniform ±Accuracy) ± aim variance (|2d20-21| - AGI
  modifier - skills - scope), floored at 0. The projectile then flies along the resulting line and can
  hit anything in its path ([Missile combat](https://wiki.cavesofqud.com/wiki/Aim_variance)).
- Ranged attacks apply -5 DV to the target unless it has Swift Reflexes (same source).
- **Must keep:** projectiles are physical, travel a line, and stop at the first thing they hit (allies
  in the way are a real cost). Better accuracy is a real stat.
- Deterministic form: the shot follows the exact Bresenham line. "Accuracy" becomes max effective
  range, or a penalty to PV beyond range. Show the line and its first blocker before you confirm.

**3.6 Thrown weapons.**
- Range is 4 + Strength modifier + 1d6. Landing distance is off by 1d3-2 cells and the angle by up to
  ±10°, reduced by Agility; Deft Throwing halves the angle error
  ([Thrown](https://wiki.cavesofqud.com/wiki/Thrown_weapon_combat)).
- Thrown objects cannot be dodged.
- Any item can be thrown: non-weapons deal 1d21-2 with a PV cap of 6. Grenades carry scripted effects.
- **Must keep:** anything can be thrown, it lands on a tile, and it triggers that tile's interactions
  (a jar of oil breaks, a torch ignites).
- Deterministic form: range = base + Strength, exact landing tile, the arc shown.

**3.7 Area effects.**
- Grenades, gases, liquids and electrical arcs (sections 8 and 9) all act through tiles, not targets.
- Deterministic form already works: show the affected tiles a turn ahead (the creature's intent), then
  resolve them exactly.

**3.8 Resistances.**
- Elemental resistance runs 0-100 and cuts damage by that percentage; 100 is immunity
  ([Shock/damage types](https://wiki.cavesofqud.com/wiki/Shock)).
- Keep it, but as small integer steps ("halve", "immune"). That avoids percentage-bonus progression,
  which is a non-goal.

## 4. Body and anatomy

- **Data-driven bodies.** Bodies.xml defines body part types, variants and anatomies. A creature picks
  one with `<part Name="Body" Anatomy="Spider" />`.
  ([Modding: Bodies](https://wiki.cavesofqud.com/wiki/Modding:Bodies))
- **Types and variants.** A type is abstract: Hand covers a human hand, a tendril and a robot
  manipulator. A variant (Tentacle is a variant of Hand) changes behaviour and what can be equipped.
- **Part flags.**
  - Laterality: Left or Right.
  - Mobility: a weight for how much the part contributes to movement; losing it cuts move speed by
    that share.
  - Appendage: the part can be severed.
  - Abstract: thrown-weapon, missile-weapon and floating-nearby slots, which are not real limbs.
  - Mortal: losing it kills, as with a head.
  - Integral, and Extrinsic: granted from outside, such as robo-arms.
  - DependsOn: feet depend on legs.
  - DefaultBehavior: the part's natural weapon or tool, such as Beak or SoftManipulator.
- **Severed parts become items.** Each part names the blueprint it drops (`SeveredHeadBlueprint`,
  fallback `GenericHead`).
- **Equipment by slot.** Items equip to body parts. The part's variant decides what fits. Each part
  holds one item, and some items take several parts, such as two-handers. Multiple parts of the same
  type have their armour DV averaged ([DV](https://wiki.cavesofqud.com/wiki/DV)).
- **The UI follows the body.** The 2024 UI's equipment screen "maps to the character's body layout" and
  changes as limbs are gained or lost
  ([PC Gamer, June 2024](https://pcgamer.com/games/roguelike/my-favorite-roguelike-where-you-can-grant-a-chair-the-gift-of-sentience-just-got-a-ui-update-that-makes-it-far-more-approachable)).
  Mutations such as Multiple Arms add parts
  ([PC Gamer](https://www.pcgamer.com/you-can-have-like-12-arms-in-caves-of-quds-new-update)).
- **Dismemberment is rare.**
  - Axes have a passive chance on penetrating hits. The Dismember skill is an active version with a
    30-round base cooldown that Willpower shortens.
  - Decapitate requires Dismember. The serrated mod and some relics also dismember
    ([Dismember](https://wiki.cavesofqud.com/wiki/Dismember)).
  - The wiki says limbs are lost "very infrequently". Only five creature types can decapitate
    ([Regeneration](https://wiki.cavesofqud.com/wiki/Regeneration)).
  - A lost limb takes its implant with it and refunds its license points
    ([Implant](https://wiki.cavesofqud.com/wiki/Implant)).
- **Regrowth.**
  - The Regeneration mutation has a (level x 10)% chance per turn to regrow a limb, one limb at a time,
    parents before children.
  - Otherwise you need consumables: ubernostrum injectors or a regeneration tank.
  - Two-headed prevents death by decapitation ([Regeneration](https://wiki.cavesofqud.com/wiki/Regeneration)).
- **Voluntary Dismemberment** lets you remove your own limbs. A late-2024 pre-1.0 update added it
  ([PC Gamer](https://www.pcgamer.com/hooray-you-can-now-voluntarily-amputate-your-own-limbs-in-the-last-major-update-before-full-release-for-the-best-roguelike-out-there/)).
- **Important contrast with our design.** In Qud, damage goes to one shared HP pool. Body parts
  matter for *equipment, natural weapons, mobility and dismemberment*, not as separate wound tracks.
  Our rules/body/ (wounds per part, critical condition at 0 on a vital part) is closer to Cataclysm.
  That is a deliberate fit with pillar 3, so keep it. Copy Qud's anatomy data model, which drives slots
  and natural weapons and supports any creature shape, on top of our wound model.

## 5. Character creation and growth

**Genotypes and subtypes.**
- Mutants pick one of 12 callings. True Kin (unmutated humans) pick one of 12 castes from three
  arcologies ([Player Character](https://wiki.cavesofqud.com/wiki/Player_Character);
  [Mutant](https://wiki.cavesofqud.com/wiki/Mutant); [Caste](https://wiki.cavesofqud.com/wiki/Caste)).
- A subtype gives attribute bonuses, starting skills and starting items; callings also give
  reputation.
- Castes carry regional flavour, for example "exceptional cold resistance" for Ibul's castes and +3
  Intelligence for the Artifex ([Caste](https://wiki.cavesofqud.com/wiki/Caste)).

**Attributes.** Point-buy: mutants spend 44 points from a base of 10 each; True Kin spend 38 from 12;
the creation maximum is 24 ([Player Character](https://wiki.cavesofqud.com/wiki/Player_Character);
[True Kin](https://wiki.cavesofqud.com/wiki/True_Kin)).

**Mutations.**
- **At creation.** Mutants buy mutations with 12 points. Each costs 1-5, and one defect (-1 to -4)
  can be taken to gain points ([Mutant](https://wiki.cavesofqud.com/wiki/Mutant);
  [Defect](https://wiki.cavesofqud.com/wiki/Defect)).
- **Defects.**
  - Physical examples: Brittle Bones (-4, +50% bludgeoning damage taken) and Myopic (-3, sight radius
    10).
  - Mental examples: Narcolepsy (-3) and Socially Repugnant (-2, -50 reputation with every faction).
  - Defects cannot be levelled and can also be gained later ([Defect](https://wiki.cavesofqud.com/wiki/Defect)).
- **Levelling.** You gain 1 MP per level. Raising a mutation costs 1 MP per level, capped at
  floor(player level / 2) + 1 and at 10.
- **New mutations.** 4 MP buys a new one, chosen from three random offers
  ([Mutations](https://wiki.cavesofqud.com/wiki/Mutations)).
- **Mental mutations** gain effective levels from the Ego bonus, which can go past the cap.
- **Morphotypes** limit the pool: Chimera is physical only and Esper mental only. Unstable Genome
  mutates you randomly over time.
- **Rapid advancement.** At level 5 and every 10 levels after, you can give one physical mutation a
  permanent +3 levels. If you hold 4 MP, you are offered a new mutation first (same source).
- **Outside sources.** Gamma moths, brain brine and sparking baetyls can add mutations or defects
  (same source).
- **Glimmer**, the total of your mental mutation levels, draws esper hunters to you. Power has a
  social and ecological cost ([Defect](https://wiki.cavesofqud.com/wiki/Defect)).

**Cybernetics (True Kin).**
- One free implant at creation, and 2 license points. Taking none gives +1 Toughness instead
  ([True Kin](https://wiki.cavesofqud.com/wiki/True_Kin)).
- Raise your license tier with credit wedges at a "becoming nook": 1 credit per tier for tiers 1-8,
  rising to 4 per tier from tier 25.
- Each implant costs license points (1 to 12) and needs a free body-part slot of the right type.
  Removing it refunds the points, but some implants are destroyed in the process
  ([Implant](https://wiki.cavesofqud.com/wiki/Implant)).

**Skills.**
- Skill trees are bought with skill points. Each tree has an entry cost of 50-150 and a free base
  skill.
- Individual powers have point costs, attribute minimums and prerequisites.
- Points per level: 50 for mutants, 70 for True Kin, plus 4 per point of Intelligence above 10
  (retroactive).
- Trees: Acrobatics, Axe, Bow and Rifle, Cooking and Gathering, Cudgel, Customs and Folklore,
  Endurance, Heavy Weapon, Long Blade, Multiweapon, Persuasion, Physic, Pistol, Self-discipline,
  Shield, Short Blade, Single Weapon, Tactics, Tinkering, Wayfaring.
- Factions teach skills through the water ritual, paid in reputation, skipping prerequisites
  ([Skill](https://wiki.cavesofqud.com/wiki/Skill)).
- Skills do **not** improve by use. The Skill page describes only point-buy.

**XP and levels.**
- Total XP for level x is 15x³ + 100: level 2 needs 220, level 10 needs 15,100
  ([XP](https://wiki.cavesofqud.com/wiki/XP)).
- Kill XP falls off with the tier gap. Only the killing blow earns it, and it is shared with your
  party leader or followers (same source).
- Other XP sources:
  - Entering a village for the first time pays 250 x zone tier
    ([Village](https://wiki.cavesofqud.com/wiki/Village)).
  - Quest steps carry explicit XP, such as `XP="1500"`, and dialogue choices can `AwardXP`
    ([Modding: Quests](https://wiki.cavesofqud.com/wiki/Modding:Quests)).
  - Wander mode gives no kill XP and more XP for discoveries, quests and water rituals
    ([Feature Friday, May 2021](https://freeholdgames.itch.io/cavesofqud/devlog/251161/feature-friday-may-7-2021)).
  - The wiki's "other sources" section is empty, and I found no XP figures for lairs or secrets.
- **Level-up rewards** ([XP](https://wiki.cavesofqud.com/wiki/XP)):
  - HP equal to Toughness;
  - skill points;
  - 1 MP (mutants only);
  - at levels 3, 9, 15… one attribute point, and at levels 6, 12, 18… +1 to every attribute.

## 6. NPCs and AI

**The Brain part.**
- Brain is "the primary part in charge of granting sentience". It is required for goals and
  autonomous action.
- XML fields: `Wanders`, `MaxWanderRadius`, `Factions` (for example `Snapjaws-100`), `Hostile`,
  `Calm`, `Aquatic`, `LivesOnWalls`, `Mobile`, `Hibernating`
  ([Modding: Creature AI](https://wiki.cavesofqud.com/wiki/Modding:Creature_AI)).
- About 27 add-on AI parts layer on behaviours: AIJuker, AIFlocks, AIShopper, AITryKeepDistance,
  AIWallWalker and others. The page names them without describing them.
- The page has a stub section titled "Goal handlers". The common understanding among modders is a
  per-creature **goal stack**: the brain pushes goals such as kill target, flee, move to or wander, and
  each turn the top goal acts or pops itself **[Unconfirmed in a public doc; the stub confirms the
  concept exists]**.

**Feelings, allegiance, opinions** (Spring Molting, 2024)
([Armithaig's notes](https://wiki.cavesofqud.com/wiki/User:Armithaig/Spring_Molting_Moddability)).
- Each creature has a Feeling toward others, from -100 to +100; below 0 is normally hostile.
- Opinions are timed, sourced events in a per-creature history. The example `OpinionPetted` is worth
  +50 for 7 days.
- Allegiance is a linked history with reasons (`IAllyReason`, with flavour text such as "I was
  charmed by their {Feature}"). The newest entry drives behaviour. The original entry is used for
  water-ritual reputation.
- `SetAlliedLeader` sets a party leader. Allegiance propagates through `PartyLeader`.

**Factions and reputation**
([Faction](https://wiki.cavesofqud.com/wiki/Faction)).
- Your reputation with each faction combines with each creature's **demeanor** (Docile, Neutral,
  Aggressive):

  | Reputation | Docile | Neutral | Aggressive |
  | --- | --- | --- | --- |
  | -600 | Hostile | Hostile | Hostile |
  | -599 to -250 | Neutral | Hostile | Hostile |
  | -249 to 249 | Neutral | Neutral (hostile in holy places) | Hostile |
  | 250 to 599 | Friendly | Friendly | Friendly |
  | 600 | Friendly | Friendly | Friendly |

- Friendly creatures can be petted.
- Neutral creatures turn hostile if deliberately struck. Friendly creatures turn on whoever attacks
  the creatures their faction is friendly to.
- There are 67 persistent factions plus generated ones (villages, sultan cults). Hidden parents
  (Beasts -475, Humanoids -475, Plants -475 and others) set the default posture.
- Wander mode starts every faction at 0 or higher
  ([Feature Friday](https://freeholdgames.itch.io/cavesofqud/devlog/251161/feature-friday-may-7-2021)).

**Followers and companions.**
- **Water ritual:** recruit a follower for the greater of 50 or 12 x (creature level - player level)
  + 200 reputation. Followers are unlimited ([Water ritual](https://wiki.cavesofqud.com/wiki/Water_Ritual)).
- **Proselytize** (Persuasion): an Ego attack against Mental Armour, one follower at a time (two with a
  social coprocessor), with a 25-round base cooldown. Failure does not anger the target
  ([Proselytize](https://wiki.cavesofqud.com/wiki/Proselytize)).
- **Beguiling** (mental mutation): adjacent targets only; roll level + Ego against MA + level. One
  beguiled follower at a time, which gains level x 5 HP. Failure makes a neutral target hostile
  ([Beguile](https://wiki.cavesofqud.com/wiki/Beguile)).
- **What companions do** (same source):
  - follow you and attack your hostile targets;
  - take orders to attack a target, move to a tile or stay;
  - have their activated abilities allowed or disallowed by you;
  - trade with you for free, and auto-equip the best armour and weapons you give them.
- Directing a companion costs 100 energy ([Action cost](https://wiki.cavesofqud.com/wiki/Action_cost)).
- Kill XP flows between leader and followers ([XP](https://wiki.cavesofqud.com/wiki/XP)).

**Targets, fleeing, item use.**
- Creatures choose hostile targets from feeling and faction, as above.
- Since 2023, creatures step out of damaging gas and away from wall traps "a little more aggressively"
  ([Feature Friday, Nov 2023](https://freeholdgames.itch.io/cavesofqud/devlog/640522/feature-friday-november-24-2023)).
- Burning NPCs with Intelligence and Willpower above 7 put out flames, rolling on the ground at or
  below 50% HP ([Temperature](https://wiki.cavesofqud.com/wiki/T)).
- NPCs reload grenades from inventory ([Thrown](https://wiki.cavesofqud.com/wiki/Thrown_weapon_combat)).
- I found no public spec for target scoring, flee thresholds, or how NPCs decide to use items. From
  play experience, NPCs use tonics, grenades and abilities and pick up gear **[Unconfirmed]**.

**For us.**
- Copy the faction x demeanor table, opinions with reasons and durations, and allegiance history.
- Make the goal stack *deterministic and shown*: the top goal's next step is the intent we draw.
- Ruairi now allows islanders to follow you if you ask (section 13). Use Qud's companion command set,
  minus the party-combat focus.

## 7. Social systems

**Conversations** ([Modding: Conversation](https://wiki.cavesofqud.com/wiki/Modding:Conversation)).
- Conversations are XML trees: conversation, start, node, choice and text.
- A `ConversationScript` part gives an object its conversation.
- Every conversation inherits `BaseConversation`, which injects the shared options: trade and the
  water ritual.
- Predicates gate nodes and choices: `IfHaveQuest`, `IfHaveItem`, `IfReputationAtLeast`, `IfTime`,
  `IfZoneTier`, `IfGenotype` and others.
- Actions change state: `StartQuest`, `FinishQuest`, `GiveItem`, `AwardXP`, `SetIntState`,
  `RevealObservation` and others.
- Conversation parts add scripted behaviour (`Trade`, `QuestHandler`, `RequireReputation`).
- Text variables pull in context, such as `=village.sacred=` and `=spice.…=`, so generated villages
  speak about their own history.

**The water ritual** ([Water ritual](https://wiki.cavesofqud.com/wiki/Water_Ritual)).
- Most non-hostile *legendary* NPCs offer it: you share a dram of water, or the liquid they prefer.
- The first ritual changes reputation by +100 to -100 depending on attitude.
- You can then trade up to 150 reputation with that NPC:
  - share a secret (+50) or gossip (+100);
  - buy a secret (-50);
  - learn a skill (its skill-point cost);
  - get a recipe or an item;
  - recruit them as a follower.
- Killing someone you have shared water with makes you an oathbreaker: -100 to -200 reputation with
  every faction.

**Secrets as currency** ([Secret](https://wiki.cavesofqud.com/wiki/Secret)).
- The journal records locations, histories, gossip and recipes automatically.
- Each secret can be sold once.
- You find secrets at shrines, in engravings, in books, through skills, in ads for merchants, and in
  water rituals.

**Trade** ([Trade](https://wiki.cavesofqud.com/wiki/Trade)).
- Fresh water is money: one dram is worth $1. Four drams weigh one pound, and waterskins hold 64
  drams.
- Prices use the item's commerce value times a multiplier from your Ego, capped at 0.95 and floored
  at 0.05. Good or bad standing shifts your effective Ego by ±1, and very good or bad by ±3.
- Any non-hostile creature that can communicate and has goods can trade.

**Villages and quests.**
- Generated villages have a mayor, tinker, apothecary, warden and merchant, plus one quest-giver
  (starting villages have a second, who starts the main quest). One in 20 villages generates
  abandoned ([Village](https://wiki.cavesofqud.com/wiki/Village)).
- Village quest types:
  - Recover a Lost Item;
  - Help with a Secret Plot;
  - Pray at or Desecrate a Shrine;
  - Make a Pilgrimage;
  - Find a Location near a Landmark, or in a Direction from one.
- Completing a quest pays +100 reputation, plus your choice of one of three rewards
  ([Village Quest](https://wiki.cavesofqud.com/wiki/Village_Quest)).
- Villages are generated from a simulated history: "A state machine simulates thousands of years of
  history", which shapes government, characters and buildings before the map is built
  ([Unity talk, 2025](https://activation.unity3d.com/resources/systems-driven-design-in-caves-of-qud)).
  Quest templates "suck the blanks out of the context"
  ([SE Daily](https://softwareengineeringdaily.com/wp-content/uploads/2025/01/SED1801-Caves-of-Qud.txt)).

**The main quest is optional, and there is no railroading.**
- Players can follow the main quest line or ignore it ([Wikipedia](https://en.wikipedia.org/wiki/Caves_of_Qud)).
  The 1.0 review calls it "well-suited to pit stops"
  ([PC Gamer review](https://www.pcgamer.com/uk/games/roguelike/caves-of-qud-review/)).
- How the game avoids railroading:
  - Quests are offers in conversation, never forced scenes.
  - Steps can be skipped. The modding docs advise using `FinishQuest` "since players can skip steps"
    ([Modding: Quests](https://wiki.cavesofqud.com/wiki/Modding:Quests)).
  - Quest-givers are ordinary NPCs who can be killed.
  - Most problems have several solutions: fight, talk, trade, dig through the wall.
- Grinblat's framing: a procedurally generated start rejoins the fixed main quest later, so each run
  plays like "fan fiction of the main narrative". Static quest hubs are "places to come home to"
  ([Narrascope talk](https://2021.narrascope.org/morefiles/CavesOfQud-ADecadeOfWorldbuilding-JasonGrinblat-Narrascope2020.pdf)).
- Bucklew: the systems are "not random", and their stories are "still authored" through weighted
  actions ([Unity talk](https://activation.unity3d.com/resources/systems-driven-design-in-caves-of-qud)).

## 8. Items and interactions

**Item tiers and loot.**
- Item tier (0-8) is set per blueprint, for example flamethrower tier 4. Chest loot follows zone tier
  ([Zone tier](https://wiki.cavesofqud.com/wiki/Zone_tier)).
- Mods appear on random loot with weighted rarity
  ([Item mod](https://wiki.cavesofqud.com/wiki/Item_mod)).
- Unknown artifacts must be examined:
  - an Intelligence roll against the item's *complexity* (up to 9);
  - partial successes give a partial name;
  - zero successes break the item ([Identify](https://wiki.cavesofqud.com/wiki/Identify)).

**Containers and weight.** Carry capacity is 15 x Strength; above it you are overburdened and cannot
move ([Carry capacity](https://wiki.cavesofqud.com/wiki/Carry_capacity)). Chests, bags and liquid
containers are objects with inventories or liquid volumes.

**Liquids** ([Liquid](https://wiki.cavesofqud.com/wiki/Liquid)).
- Liquids are measured in drams. They pool on floors and spread by *fluidity* (honey 10, oil 40).
- Liquids that touch mix and stack prefixes ("inky sugary bloody water").
- Anything standing in a liquid is coated in it.
- You can pour any amount from container to container or onto a tile, and fill a container from a
  pool.
- Each liquid has a base, freezing, flaming and vaporizing temperature; water becomes scalding steam.
- Liquid behaviours:
  - slippery: gel, oil, slime;
  - sticky, up to 12 turns stuck: honey, sap, asphalt, wax;
  - corrosive: acid, which eats organic containers;
  - rusting: brown sludge.
- Depth matters: 200-2000 drams is wading, 2000+ is swimming
  ([Move speed](https://wiki.cavesofqud.com/wiki/Movespeed)).

**Fire and temperature** ([Temperature](https://wiki.cavesofqud.com/wiki/T);
[Burning](https://wiki.cavesofqud.com/wiki/Burning)).
- Every object has a temperature. Ambient is 25.
- Default thresholds: flaming at 350, freezing at 0, brittle at -100, vaporized at 10,000.
- Each turn, an object's temperature moves toward ambient by the greater of (difference / 50) or 5.
- Burning damage scales with degrees above the flame point: 1 per turn up to 100 over, 5-6 per turn
  past 900 over.
- Cold slows you: quickness drops in proportion to how close you are to brittle. *Frozen* blocks
  physical action.
- Heat and cold resistance reduce harmful changes.
- Fire spread between adjacent objects is not described on these pages. I believe it works through
  heat transfer to flammable neighbours **[Unconfirmed]**.

**Electricity** ([Electrical Generation](https://wiki.cavesofqud.com/wiki/Electrical_Generation)).
- Each 1000 charge spent adds one arc to an adjacent creature. Arcs "always prioritize jumping into
  liquid pools before creatures", travel better through physical media than air, and pass through
  walls.
- Arcs can hit friends.
- Powered items run on energy cells and charge.

**Gas** ([Gas](https://wiki.cavesofqud.com/wiki/Gas)).
- A gas cell has a density. Above 10 it has a 25% chance per turn to spread into 1-4 neighbours; at 10
  or below it has a 50% chance per turn to vanish.
- Gas of the same type merges.
- Some gases seep through walls: corrosive, normality, plasma. Respiratory gases (poison, sleep,
  confusion) need breathing. In narrow corridors gas lingers for hundreds of turns.

**Light and darkness** ([Light source](https://wiki.cavesofqud.com/wiki/Light_source)).
- Light sources have a radius: torch 4, campfire 3, glowsphere 8.
- Tiles outside light lose colour and full detail. Light matters underground and at night.
- I did not find documentation on whether carrying light makes you more visible.

**Vision, hearing, stealth.**
- Line of sight governs what you see. Myopic caps your sight radius at 10
  ([Defect](https://wiki.cavesofqud.com/wiki/Defect)).
- Hidden creatures (lurkers) are found by walking adjacent: roll 1 to Intelligence against a
  difficulty of 15-23 ([Hidden](https://wiki.cavesofqud.com/wiki/Hidden)).
- I found no general player-stealth or noise system in Qud. Sleeping creatures exist and give +4 PV
  against them ([PV](https://wiki.cavesofqud.com/wiki/PV)). Cataclysm is the better reference for noise
  and stealth.

**Doors, walls, terrain.**
- Walls have high AV and can be destroyed with enough penetration. Pickaxes, jackhammers, Burrowing
  Claws and corrosive gas work best ([Wall](https://wiki.cavesofqud.com/wiki/Wall)).
- Fences are weaker. Vents emit gases. Force fields are temporary walls.
- Security doors need cards. The game lets you "drill through walls with a jackhammer or melt rock
  into lava" ([PC Gamer review](https://www.pcgamer.com/uk/games/roguelike/caves-of-qud-review/)).

**How the interactions compose.** Every item above is a set of parts:
- liquid volume, temperature, flammable, conductive, light source, container, door;
- with events between them: "heat applied", "entered cell", "coated", "charge discharged".

That is why "pour oil, throw torch" or "lure a snapjaw into the conductive puddle and zap it" work
without special cases (section 10).

## 9. Crafting and tinkering

**Bits** ([Bits](https://wiki.cavesofqud.com/wiki/Bits)).
- Bits are abstract crafting materials. Four common scrap types are lettered A-D; eight rarer tiers
  are numbered 1-8, up to metacrystals.
- Disassembling gives the item's most valuable bit, plus a 50% chance at each other bit. Toolkits
  improve the odds.

**Tinkering skills** ([Tinkering](https://wiki.cavesofqud.com/wiki/Tinkering)).
- The base skill shows what an item is made of.
- Disassemble gives a 25% chance to learn the item's recipe, and 15% per mod.
- Tinker I, II and III build low, mid and high-tier schematics; each grants one free schematic.
- Other skills:
  - Repair broken items with bits.
  - Recharge cells.
  - Scavenge scrap from garbage.
  - Deploy grenades as mines, or missile weapons as turrets.

**Schematics.** Data disks teach a specific item or mod (same source). Legendary NPCs teach recipes in
the water ritual for 50 x tier/3 reputation ([Water ritual](https://wiki.cavesofqud.com/wiki/Water_Ritual)).

**Item mods** ([Item mod](https://wiki.cavesofqud.com/wiki/Item_mod)).
- Usually at most 3 per item.
- A mod's bit cost is its highest bit plus the item's tier, with +1 per existing mod.
- Examples: sharp (+1 PV), reinforced (+1 AV), spring-loaded (+5-10 MS), and filters (protection from
  gas).
- Mods make items more complex to identify.

**Cooking** ([Cooking](https://wiki.cavesofqud.com/wiki/Cooking);
[Meal Preparation](https://wiki.cavesofqud.com/wiki/Meal_Preparation);
[Random cooking effects](https://wiki.cavesofqud.com/wiki/Random_cooking_effects)).
- You cook at a lit campfire or clay oven, up to three times before the counter resets when you get
  hungry.
- The wiki says cooking is "not meant as a survival mechanic"; eating only staves off movement
  penalties.
- With Meal Preparation you choose up to two ingredients and preserve fresh food. Each ingredient
  contributes an effect *family* (heat and fire, regeneration, gas-breathing), and the meal gets a
  dynamically generated effect.
- Carbide Chef inspiration invents new named recipes.
- I could not confirm the exact composition rules (how many effects per meal, triggered vs passive,
  durations). From play experience, meals give one passive buff and a "when X, chance of Y" trigger
  that lasts until your next meal **[Unconfirmed]**.

## 10. Engine architecture (from the modding docs)

**Composition.**
- A GameObject is a bag of Parts. Bucklew: "classic object hierarchies just don't really work".
  Objects "relate to one another with an event-based structure, rather than a functional hierarchy".
  Composition gives "a linear growth of complexity for maintenance, rather than exponential"
  ([SE Daily](https://softwareengineeringdaily.com/wp-content/uploads/2025/01/SED1801-Caves-of-Qud.txt)).
- The 2015 IRDC talk's goal: remove code as a barrier, so "the 4,000th item takes about the same
  effort as the fifth" (paraphrased by [Game Developer](https://www.gamedeveloper.com/design/-play-82-irdc-us-2015)).

**Parts** ([Modding: Parts](https://wiki.cavesofqud.com/wiki/Modding:Parts)).
- `IPart` is the base. Specialised bases include BaseMutation, IActivePart, IPoweredPart and
  IModification.
- Parts are attached in XML with `<part Name="X" Field="value"/>`; fields can be set from XML.
- Code reads them with `TryGetPart<T>()`. Simple data uses `<tag>`, `<property>` and `<intproperty>`
  instead of a part.
- Common parts: Render, Description, Physics, Body, Brain, Inventory, ConversationScript, Commerce,
  LiquidVolume, MeleeWeapon, Armor. Render, Description, Body, Brain, ConversationScript and Mutations
  are named in the docs cited here; the rest are **[Unconfirmed names]**.

**Blueprints** ([Modding: Objects](https://wiki.cavesofqud.com/wiki/Modding:Objects);
[Snapjaw Mages tutorial](https://wiki.cavesofqud.com/wiki/Modding:Tutorial_-_Snapjaw_Mages)).
- ObjectBlueprints.xml holds `<object Name=… Inherits=…>` with child tags: part, stat, tag, property,
  intproperty, inventoryobject (which can sample `@PopulationTable`), mutation, skill, mixin, builder.
- Inheritance chains: shrewd baboon, then Baboon, BaseApe, Humanoid, Creature.
- The tag `BaseObject = *noinherit` marks an abstract base.
- `Load="Merge"` patches an existing blueprint. `removepart` and `removemutation` subtract from it.
- Mixins copy parts across branches. A parent's part can silently override a child's setting.

**Events** ([Modding: Events](https://wiki.cavesofqud.com/wiki/Modding:Events)).
- Legacy *string events*: `RegisterPartEvent(this, "AwardXP")`, `FireEvent(Event.New("AwardXP",
  "Amount", 50))`, and handlers that switch on `E.ID`.
- *Minimal events* (MinEvent, from v200) are typed, pooled classes such as `GiveDramsEvent` or
  `EndTurnEvent`. Parts opt in with `WantEvent(int ID, int cascade)` and handle each type in a typed
  `HandleEvent(...)`.
- Returning false stops propagation: a part can *veto* an action.
- Cascade bits decide whether an event on a creature also reaches its equipment, inventory, slots or
  components.
- Since 2024, `IEventHandler` lets any class, and game systems, listen. `Registrar.Register` takes an
  `EventOrder` and can listen to objects outside the cascade, such as the player or the game
  ([Spring Molting notes](https://wiki.cavesofqud.com/wiki/User:Armithaig/Spring_Molting_Moddability)).
- The usual pattern is query events ("Get…", which collect modifiers) and before/after pairs
  ("BeforeX" can veto; "AfterX" reacts) **[pattern inferred from names; partly unconfirmed]**.

**Effects** ([Modding: Effects](https://wiki.cavesofqud.com/wiki/Modding:Effects);
[Effect list](https://wiki.cavesofqud.com/wiki/Effect)).
- An Effect is a component with type bit flags: Mental, Metabolic, Respiratory, Circulatory, Contact,
  Field, Structural and others, plus class flags (Minor, Negative, Removable, Voluntary).
- Type flags decide applicability: no mental effects without a Brain, no circulatory effects on things
  that cannot bleed.
- Effects receive events like parts do. Examples: bleeding, burning, stuck, prone, confused, frozen,
  covered in liquid, phased.

**Saving** ([Modding: Serialization](https://wiki.cavesofqud.com/wiki/Modding/Serialization_(Saving/Laoding))).
- Saves are binary blobs. `[Serializable]` public fields are written automatically. Components
  override `Write` and `Read` with SerializationWriter and SerializationReader, and helpers write
  object references.
- Since 2024, unknown mod parts are stripped on load and the game backs saves up. `IScribed` types
  allow adding or removing fields, but not changing a field's type.
- Frozen zones live in a separate cache (section 1).

**The engine.**
- It started as a ".NET 2.0 console app". The whole simulation runs on a second thread, with
  presentation fully separate.
- Bucklew ported the 500,000-600,000-line codebase to Godot as an experiment over a weekend after
  "Unity had a big flare up" ([SE Daily](https://softwareengineeringdaily.com/wp-content/uploads/2025/01/SED1801-Caves-of-Qud.txt)).
  This supports our rule that rules/ is scene-free and presentation only reads.

**Mirroring it in Godot 4 / GDScript (proposal).**
- **Entity.** A plain `RefCounted` (`class_name Entity`) with `id: StringName`,
  `blueprint: StringName`, `parts: Array[Part]` and `effects: Array[Effect]`.
  - Do not use Nodes for rules objects. Thousands of items and frozen zones must be cheap and
    headless-testable.
  - Presentation keeps a Node3D/Sprite3D view per *visible* entity, keyed by id.
- **Part.** A `RefCounted` base with `entity` (a weak reference), `wants(event_id) -> bool`,
  `handle(ev) -> bool` (false means stop), `to_dict()` and `from_dict()`.
  - Subclasses: `Render`, `Body`, `Physics` (weight, solid, temperature, flammable, conductive),
    `LiquidVolume`, `Container`, `Brain`, `Faction`, `Conversation`, `Commerce`, `MeleeWeapon`,
    `Armor`, `LightSource`, `Door`, `Powered` (charge and *System dampening*).
- **Blueprints as Resources.** `BlueprintDef` (a Resource with a stable id, `inherits`, a part
  list with params, tags, stats and inventory) loaded from `.tres`, or from one JSON or `.tres` per
  content pack.
  - Resolve inheritance once at load, validate it, and fail tests on unknown parts or ids.
  - This matches the CLAUDE.md rule "Content is Resources with stable string IDs".
- **Events.** One `GameEvent` base class with a `StringName` id, typed subclasses for hot paths
  (`BeforeMove`, `AfterMove`, `GetDefense`, `TakeDamage`, `HeatApplied`, `EnteredCell`, `EndTurn`),
  and a generic dictionary payload for rare ones.
  - Dispatch: `entity.fire(ev)` loops over parts that want that id, in a fixed priority order, then
    over effects, then cascades to equipped items if `ev.cascade & EQUIPMENT`.
  - Cache "which parts want which ids" per entity so dispatch is a dictionary lookup.
  - Avoid Godot signals for rules events. Their order is not something we control, and they are hard
    to veto and serialize.
- **Zone.** A grid of cells, each a list of entity ids; a zone-level part list (ambient light,
  temperature); and the timeline (energy per actor, a deterministic order).
  - Only the active zone ticks. Others are frozen to dictionaries and caught up from schedules on
  thaw (our improvement).
- **Saves.** Versioned JSON per section (hero, lineage, settlement, world, settings), with
  `to_dict`/`from_dict` per part and frozen zones as per-zone JSON. That is already in our rules.
- **Simplify.**
  - One event model, not string plus minimal.
  - No pooling until profiling says so.
  - No mixins at first; inheritance plus merge is enough.
  - No population tables until we have random loot.
  - No cascade bits beyond equipment and inventory.
  - Keep the Brain goal stack small: Idle/Schedule, MoveTo, Flee, Attack, UseItem, Follow.

## 11. Death, saves and difficulty

- **Modes.**
  - Classic: permadeath; the run ends unless you were in a precognition vision or dominating a
    creature ([Death](https://wiki.cavesofqud.com/wiki/Death)).
  - Roleplay: checkpoints are saved automatically on entering or leaving a settlement, or manually at
    one, and you can reload on death.
  - Wander: Roleplay's checkpoints, plus most creatures start neutral, kills give no XP, and
    discoveries, quests and water rituals give more
    ([Feature Friday, May 2021](https://freeholdgames.itch.io/cavesofqud/devlog/251161/feature-friday-may-7-2021);
    [PC Gamer, 2021](https://pcgamer.com/complex-roguelike-caves-of-qud-is-getting-non-roguelike-and-exploration-modes)).
  - Daily: a permadeath challenge mode ([Player Character](https://wiki.cavesofqud.com/wiki/Player_Character)).
  - The mode cannot be changed after starting.
- **The death screen** shows score, turns and your chronology from the journal (same Death page).
- **Why permadeath.** Grinblat: permadeath "serves an important role in encouraging a sort of
  horizontal exploration of the game space"
  ([Game Developer](https://www.gamedeveloper.com/design/tapping-into-the-potential-of-procedural-generation-in-caves-of-qud)).
  Bucklew added the softer modes because he no longer has time for a roughly 1,000-hour RPG, and few
  players are strong at both the tactics and the reading
  ([RPG Site, 2026](https://www.rpgsite.net/interview/20000-brian-bucklew-caves-of-qud-interview-expansions-switch-port-unity-controller-support-coffee)).
- **For us.** Our hero can die while the bloodline and hub persist. That is a third model: permadeath
  for the character, persistence for the world. It suits "the world remembers". Consider a Roleplay
  equivalent: a checkpoint when you enter the hub, as an option.

## 12. Onboarding and barrier to entry

- **What new players struggle with.**
  - The 1.0 review: "it may take you a hundred hours to really get to grips with and master Qud".
  - Players need a high tolerance for "run-ending… surprises".
  - Working out what happened in the last combat round can be frustrating.
  - Just learning to control the character frustrates genre newcomers
    ([PC Gamer review](https://www.pcgamer.com/uk/games/roguelike/caves-of-qud-review/)).
  - The wiki's beginner list shows what is not obvious: bind abilities, use look (l) on everything,
    the Alt overlay for friend or foe, rest until healed, what PV, AV and DV mean, and visiting the
    merchant ([Ten Things](https://wiki.cavesofqud.com/wiki/Ten_Things_You_Should_Do_When_You_Start_to_Play)).
- **What changed in 2024 and 1.0.**
  - The Spring Molting UI rewrite (June 2024) redesigned "almost every menu". Full mouse and gamepad
    play, a body-shaped equipment screen, and clearer quest signposting in Joppa
    ([PC Gamer](https://pcgamer.com/games/roguelike/my-favorite-roguelike-where-you-can-grant-a-chair-the-gift-of-sentience-just-got-a-ui-update-that-makes-it-far-more-approachable)).
  - A beginner tutorial (beta October 2024, main branch at 1.0) "designed to teach the very basics",
    ending as you arrive in Joppa ([devlog](https://freeholdgames.itch.io/cavesofqud/devlog/809524/tutorial-beta-out-now)).
  - Its exact contents are not documented in what I read.
  - Mutation ranks are now shown on the character screen, and hidden rules are being documented
    ([Mutation overhaul devlog](https://freeholdgames.itch.io/cavesofqud/devlog/182472/mutation-overhaul-our-biggest-mutation-rebalance-ever)).
- **What the creators want next.** Screen-reader support, portrait touch controls, and readable
  layouts kept to an 80 x 25 discipline. Bucklew says the menu UI "isn't too easy" and is still
  confusing for people (paraphrase, [RPG Site](https://www.rpgsite.net/interview/20000-brian-bucklew-caves-of-qud-interview-expansions-switch-port-unity-controller-support-coffee)).
- **Lessons for our first hour.**
  - Shown intents fix the "what just happened?" problem.
  - Hover on everything replaces look-mode.
  - Avoid single-key verbs.
  - Hide the full skill and mutation tree behind deeds.
  - Never let a random roll end a run in the first hour.
  - One hand-built start zone, like Joppa, works as a known safe place.

## 13. What to copy, what to adapt, what to drop

| Qud system | Verdict | How, for us |
| --- | --- | --- |
| Zones, edges, world map, parasang nesting | **Adapt** | Keep zone-to-zone walking, a world map you enter from an open edge with no enemy in view, and travel time by terrain. Make zones smaller (the draft's ~24x16 suits isometric readability, against Qud's 80x25). Use real geography as the "parasangs" (Rathlin, the Sound, the Ballycastle coast). |
| Getting lost on the world map | **Defer** | Random, and it fights a gentle first hour. Later: deterministic weather or fog closes travel and forces walking. |
| Depth and strata | **Adapt later** | Caves (Bruce's Cave), sea caves and cellars as hand-built depth zones. Tier rises with depth, as in Qud. |
| Fixed backbone, generated filler | **Adapt** | Everything hand-built for now. Keep a data path for zone templates (encounters added to built zones) for later. |
| Zone persistence and freezing | **Copy, improve** | Persist every change. Freeze unvisited zones, then catch up from schedules on thaw (draft spec). |
| Energy, QN, MS, action costs, carry-over | **Copy** | Drop the ±10% jitter. Use a fixed tie-break. Show the next actor order. |
| d20 to-hit vs DV | **Adapt** | No rolls. Dodge becomes positional (step out of the shown attack) plus a "helpless" state (stuck, prone, overburdened) that removes it. |
| Penetration vs AV | **Adapt** | Deterministic count of penetrations from PV-AV bands, shown on hover. Strength caps per weapon. Per-part AV. |
| Crits and weapon-class riders | **Adapt** | Conditional crits (flanked, unaware, prone, weak part). Keep the class riders: blade bleeds, axe cleaves or severs, cudgel dazes, long blade pierces. |
| Missile path physics | **Copy, deterministic** | Exact line, first blocker hit, shown before you fire. Bows and slings rather than guns (technology fails). |
| Throw anything | **Copy** | Exact landing tile with a shown arc. Items break, spill and ignite on landing. |
| Single HP pool | **Drop** | Keep our per-part wounds (Cataclysm-like) and critical condition. |
| Anatomy data, slots, natural weapons, severing | **Copy** | Bodies as Resources (types, variants, laterality, mobility weight, mortal, severable). Equipment by slot. Severed parts become items. Rare and telegraphed. |
| Regrowth | **Adapt** | Through cultivation (Body) or a place-of-power rite, not consumables only. |
| Genotype, calling and caste | **Adapt** | Origins and Aspects (our layer) take the role of calling or caste: attribute nudges, a start action, starting gear, starting reputation. |
| Point-buy attributes | **Adapt** | Our five attributes (S, D, C, E, R) with point-buy. Growth by allocation, then class. |
| Mutations, MP, 3 random offers, defects | **Adapt** | Map onto deed-earned powers at milestone levels. Replace random offers with offers drawn from recorded deeds. Keep defects as optional creation trade-offs (traits). Keep a Glimmer-like "power draws attention" rule. |
| Rapid advancement | **Adapt** | Our evolution at 12 and specialisation at 9 are its cousins. No flat +3 levels; a tactical change instead. |
| Cybernetics | **Drop or replace** | Technology barely works. Replace with System-bonded items or runes slotted into body parts, with a license-like budget tied to Soul or Core cultivation. Becoming nook becomes an altar at the place of power. |
| Skill trees by points | **Adapt** | Our "skills by use" plus trainers. Keep Qud's tree shape (free base skill, then powers with prerequisites) and the faction trainer paid in reputation. |
| XP from kills, quests, discovery | **Adapt** | We pay XP for resolved sites (draft). Add discovery XP for first entry to a place (Qud: 250 x tier) so explorers and talkers level too, as in Wander mode. Do not pay kill XP. |
| Brain, goal stack, AI parts | **Copy, deterministic** | Small goal stack whose top step is the shown intent. Behaviour parts (keeps distance, flocks, flees when hurt, hunts sound). Schedules for islanders. |
| Faction x demeanor hostility table | **Copy** | Our attitude -2..+2 can map onto it. Neutral creatures turn hostile when struck; friends defend friends. |
| Opinions with reasons and duration | **Copy** | Ties straight into the deed journal: "Cathal dislikes you: you took his catch (3 days)". |
| Followers: water ritual, proselytize, beguile | **Adapt** | Ruairi: islanders follow only if you ask. One "ask to follow" through talk, gated by attitude and their own wants. Qud's command set (attack, go to, stay, allow abilities, equip from gifts). Party combat is not a focus. |
| Conversations (XML tree, predicates, actions, base conversation) | **Copy** | Conversation Resources with predicates and actions. A base conversation injects trade, give, ask and follow into every NPC. |
| Water ritual | **Adapt** | A System-flavoured bond rite ("sharing salt and water", or a System oath). Reputation exchange; breaking it brands you oathbreaker. |
| Secrets as currency, journal | **Copy** | Journal entries for places, history and recipes, tradeable once. They suit a LitRPG "System notes" view. |
| Water as money | **Adapt** | Not water: Rathlin has rain. Use a System-made token, salt, or barter by value. Keep "currency is a physical item with weight". |
| Prices by stat and reputation | **Copy** | Use Ego-equivalent (presence) and attitude bands, and show the price breakdown on hover. |
| Generated villages and quests | **Defer** | Hand-built holds first. Later: quest templates (recover, find near a landmark, pilgrimage) filled from hold context. |
| Optional main quest, no railroading | **Copy** | Only the opening is guided (cross to Rathlin). Everything else is an offer. Every quest-giver can die; steps can be skipped; several solutions. |
| Liquids (drams, pools, mixing, coating, pour) | **Copy, small set** | Water, seawater, oil, blood, sap, mead or ale, and one magical liquid. Coating drives fire and electricity interplay. |
| Temperature and fire | **Copy, simplified** | Integer heat per object, flame point, burning damage bands, decay toward ambient. No hunger or temperature upkeep (non-goal); temperature only as a physical property. |
| Electricity | **Adapt** | Lightning is *magic* (System) and reliable. Arcs prefer liquids and pass through metal. Mundane batteries or engines barely work: a "dampened" property. |
| Gas | **Adapt, deterministic** | Density spreads by a fixed rule (to the lowest neighbours each turn), not by chance. Sea wind as a zone property. |
| Light radius, darkness | **Copy** | Torch 4 and similar radii. Night and caves dark. Maybe light makes you seen (Cataclysm-style). |
| Hidden things and search | **Adapt** | Deterministic: reveal when adjacent if Perception ≥ difficulty. Hover shows "you sense something". |
| Stealth and noise | **Borrow from Cataclysm** | Qud is thin here. Our draft already has creatures that hunt sound. |
| Destructible walls, digging | **Copy** | Walls with AV and HP. Tools (pick, axe, crowbar) and magic dig. Big interconnectivity payoff. |
| Artifact identification | **Adapt** | No breaking rolls. Unknown System items reveal properties through use or a skill threshold. |
| Bits, disassembly, schematics, mods | **Adapt** | Salvage to materials (scrap iron, timber, cloth, System shards) with deterministic yields. Learn recipes from people, books, or by taking apart. Up to 3 mods (runes, temper, edge). Recharging becomes re-attuning. |
| Cooking | **Defer, then adapt** | Fits the hub and the campfire. Ingredient families give a deterministic buff plus a conditional trigger. No hunger upkeep. |
| GameObject + Parts + Blueprints + Events | **Copy** | The core architecture (section 10). |
| Classic permadeath | **Adapt** | Hero permadeath, world persists, the bloodline carries on. Optional hub checkpoint mode. |
| Wander mode | **Consider later** | A low-violence mode suits "story optional" players. |
| 80x25 ASCII and look-mode UI | **Drop** | HD-2D isometric view, hover explanations, mouse-first. |

**Recommended build order: three "Qud bones" milestones, smallest playable slices**

1. **Bones 1: entities, events and one living zone.**
   - Build the Entity, Part, Event and Blueprint core in rules/: inheritance resolution, validation
     and to_dict saves.
   - Port the existing actors and items onto it.
   - One hand-built zone with an energy timeline (QN, MS and action costs, deterministic order).
   - Shown intents from a minimal Brain goal stack (Idle/Schedule, MoveTo, Attack, Flee).
   - Deterministic penetration vs per-part AV; throw anything onto an exact tile.
   - Playable test: walk Church Bay; an islander follows a schedule; a beast attacks, the islander
     flees, you throw a rock, and every number shows on hover. Save and load round-trip byte for byte.
2. **Bones 2: many zones, factions and talk.**
   - Zone edges and a world map: Rathlin, the Sound and Ballycastle, with travel time and the
     "no enemies in view" rule.
   - Frozen zones with schedule catch-up.
   - The faction x demeanor table, opinions with reasons, and the deed journal feeding them.
   - Conversation Resources with a base conversation (talk, trade, give, ask, ask to follow).
   - Physical currency and attitude-based prices.
   - Playable test: cross to Rathlin; anger one islander and watch their faction shift; trade; kill
     an NPC and see it remembered across zones and saves; ask one to follow and give them a spear.
3. **Bones 3: materials and interactions.**
   - Liquids (pools, pour, coat, a small mixing table), temperature and fire, magical lightning
     arcing through water, and destructible walls.
   - Light radius and night.
   - Containers and weight; salvage to materials, one learned recipe, and item mods (runes).
   - Playable test: three different solutions to the seal bull at the East Lighthouse, by fire (oil
     and torch), by lightning (wet rocks), and by talk or luring, none scripted, all from parts and
     events.

After these, the hub (Loop Hero placement) and the LitRPG layers sit on top of a world that already
behaves like Qud.

---

**Source gaps** (stated plainly):
- No public primary source for zone-freeze timing or catch-up.
- No public source for the AI goal stack internals, target scoring or flee thresholds.
- Cooking effect composition rules were not confirmed.
- Fire spread mechanics were not confirmed.
- The tutorial's contents are not described in coverage I could reach.
- The GitHub issue on repopulation could not be read because of a fetch limit.
- XP for secrets and lairs is undocumented on the wiki.
