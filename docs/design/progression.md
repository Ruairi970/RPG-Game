# Progression (pivot, 2026-12-20)

Source: Ruairi's progression brief ("The Tidelands", v1.0, kept outside this public repo in the
project files as pre-production/progression-brief.md). Ruairi: "adapt the development cycle to pivot
in the direction it points to, but stay in godot". The brief says the owner's instructions win, so
we take its progression systems and keep our world (System-Earth) and the single survivor.
Ruairi, 2026-12-20 00:07: the world stays Earth, with a start like Elijah's where you develop a hub;
gameplay pivots toward Caves of Qud and Cataclysm ("functionally the gold standard"), made easier to
get into and better looking. He rejected both the Darkest Dungeon and the Tidelands combat. The view
(top-down tiles, side view or isometric) is waiting on his choice; the rules below are view-independent.

Promise: **your history becomes your build.** Two survivors with the same origin and archetype reach
the class gate with different options because of what they did.

## Layers (replace the old Skill Selections at levels 3 and 6)

| Layer | Rule here | Changes |
| --- | --- | --- |
| Origin -> Aspects | Each origin gives 3 of Wild, Learned, Martial, Craft | Which archetypes you can wake as |
| Archetype (level 1) | Wildcaller needs Wild+Learned, Breaker needs Martial, Artificer needs Craft+Learned | A starting action that stays useful |
| Attributes | Strength, Dexterity, Constitution, Ethera, Regeneration (always this order); all start at 4; 5 free at creation, 2 per level for levels 2-5 | Body parts, strike, speed, energy |
| Journal (My Path) | Every deed with id, site, turn, level, actor, target, source and phase (before or after awakening, before or after class) | The only input to class, feat and affinity checks |
| Class (level 5 gate) | Earned by recorded deeds; the archetype's baseline is always offered; XP stops at 5 until you choose | Defining action, passive, growth of 5 points a level from 6 |
| Cultivation | A practice mark per resolved site; Body, Mind, Soul, Core ranks 1-3 cost 1/2/3 marks | How existing power works (energy bottleneck, Core character) |
| Feats, affinities | Named once-only deeds; affinities earned by two distinct acts | Stronger later offers; class checks |
| Specialisation (level 9) | Shelter, Pursuit or Insight, tailored to the build | +2 growth a level, a cultivation benefit |
| Evolution (level 12) | One existing action evolves: a reliable default plus one shaped by Core, class, affinity or deed | Tactics; the old deed evolutions live here |

Kept from M3-M4 and still separate: bloodlines (heritable line, awakening by conduct), skills by use
with techniques (counts as training), traits (point-buy quirks), wounds on body parts, Resonance.

## Clock (short campaign, all in one config)
- Experience follows Caves of Qud's mix (Ruairi, 2026-12-20): creatures by level gap
  (`5 x max(0, creature level - your level + 3)`, so nothing 3 or more levels below you pays),
  25 XP for the first visit to each zone, and quests and secrets (Bones 2). 100 XP a level, cap 12.
  A first visit pays once, kept in the save; reload and repeated menu actions never pay twice.
- Level 5: class gate (XP paused until a class is chosen). Level 9: specialisation. Level 12:
  evolution, then the finale. A long-form config (class 10, specialisation 100) stays documented only.

## Numbers (first pass; combat wiring waits for the view)
Energy follows the brief exactly; health and damage are rescaled to our body parts.

| Quantity | Rule |
| --- | --- |
| Effective S, D, C | each x (1 + 0.10 x Body rank), floored |
| Torso max hp | 6 + floor(C / 2) (C 4 gives 8, as before) |
| Head and each limb max hp | 3 + floor(C / 4) |
| Strike damage | floor(S / 2) + floor(D / 6) |
| Speed | 3 + floor(D / 4) (D 4 gives 4, as before) |
| Max energy | 12 + 3 x E |
| Energy gathered a turn | 3 + floor(R / 2) + 2 x Mind |
| Energy processed a turn | 6 + 3 x Soul |
| Energy restored at each hero turn | min(gathered, processed), capped by what is missing |
| Max energy in one action | 8 + 4 x Soul |

Raising a maximum never heals: current hp and energy are clamped, never topped up.
Origin verbs (arc, stabilise, shove, hamstring) stay once a fight with no energy cost: they are
what you could do before the System.

## Archetypes and classes on the grid (Q8.1)
The table below is the first pass from the side-view build. Q8.1 rewrote the classes for the grid:
see docs/superpowers/specs/2026-12-24-q8-classes-design.md for the six on offer (Rootbinder,
Stormcaller, Chain Guard, Wake Duelist, Lampwright, Glasswright). Hidebound waits for befriending.

## Archetypes and classes (first pass; names are placeholders for Ruairi)
| Archetype, start action | Class | Qualification (from the journal) | Growth S/D/C/E/R |
| --- | --- | --- | --- |
| Wildcaller, Mark (4 energy: 1 damage, next hit on it +2) | Rootbinder | Baseline | 0/1/1/2/1 |
| | Hidebound | Befriend a creature, then protect an ally in danger | 1/1/1/1/1 |
| | Stormcaller | Finish two different fights with an energy action | 0/1/0/2/2 |
| Breaker, Hold (3 energy: the next hit on you loses 2 + floor(C/4)) | Chain Guard | Baseline | 2/1/2/0/0 |
| Artificer, Salvage (2 energy: strip a part from a prop or wounded enemy; next strike +2) | Lampwright | Baseline | 0/1/1/2/1 |

Further classes (Lifewright, Fen-style knight, Duelist, Glasswright, Lockmaster equivalents) come in
P3 once affinities, interrupts and crafting exist.
