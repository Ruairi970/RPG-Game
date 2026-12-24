# Q8 LitRPG depth: design

Ruairi said "Go ahead" (2026-12-24 18:50) after the histories milestone merged. milestones.md gives
Q8 as: classes on the grid, origin and bloodline verbs, mutations as earned powers, specialisation
and evolution, and cultivation at the hub's heart. Sources: docs/design/progression.md and Ruairi's
progression brief (project files, sections 5, 7 and 8). The brief's combat (two ranks, action
points) was rejected on 2026-12-20, so every power here is rewritten for the Qud-style grid.

## Why
Pillar 1: who you become is earned. Today the hero stops at level 5 with "held at level 5 until
classes come in a later build". The world records deeds in each zone's log, but nothing turns them
into a class, and the class files still describe the old side-view ranks.

## Split (my call; one pull request and one worker play-through each)
Q8 is three systems. CLAUDE.md asks for one system at a time, so:
1. **Q8.1 Classes on the grid** (this design): the level 5 gate works, classes are earned from what
   the hero did in the world, and each class has a grid action and a passive.
2. **Q8.2 Cultivation at the heart**: practice marks, Body, Mind, Soul and Core ranks spent at the
   claimed heart, the energy bottleneck shown in words, a Core character (Brine, Ember, Gale).
3. **Q8.3 Specialisation and evolution**: level 9 and 12 choices, feats and affinities, bloodline
   awakening and origin verbs on the grid, Hidebound and its forms.

## Q8.1 Goals
- The hero's path (Hero.journal) fills from the world: when a zone records a deed the hero earned,
  a content table turns it into a path entry, once per key. Code reads deed fields, never names.
- At level 5 a System panel opens. It lists every class of the archetype: those earned, with the
  deed that earned each, growth, the action and passive, and one trade-off; and those locked, with
  a plain hint, progress (1 of 2) and the exact rule on request. Choosing applies held levels.
- Each class has one grid action (energy cost, range, shown on hover before use) and one passive.
- From level 6 the class growth vector adds 5 attribute points a level (already in Hero.gain_xp).
- Saves keep the class, the path and any cooldowns. Older saves load with an empty class.

## Non-goals in Q8.1
Cultivation, specialisation, evolution, feats, affinities, Hidebound, a second class action by
level 8 (the brief asks for one; it comes with Q8.3, where evolution reshapes actions).

## Classes (names are placeholders for Ruairi, as in progression.md)
| Archetype | Class | Earned by (path entries) | Growth S/D/C/E/R | Action | Passive |
| --- | --- | --- | --- | --- | --- |
| Wildcaller | Rootbinder | Baseline | 0/1/1/2/1 | Root (5): a creature in sight within 6 loses its next turn's time: its shown intent waits one action. Not again on the same creature for 20 turns | Mark reaches 8 tiles |
| Wildcaller | Stormcaller | Kill two different kinds of creature with an energy action or a lightning discharge | 0/1/0/2/2 | Detonate (6): burst your Mark on a creature in sight for 3, and 1 to each creature beside it | A lightning discharge you cause gives back 2 energy |
| Breaker | Chain Guard | Baseline | 2/1/2/0/0 | Counter (2): strike a creature beside you for your strike damage plus all that Hold has stopped since your last Counter | Hold stops 1 more |
| Breaker | Wake Duelist | Spoil the shown attack of two different creatures (it was aimed at you and you killed, dazed or left its reach before it landed) | 2/2/0/0/1 | Flurry (4): two strikes at a creature beside you that is exposed (flanked, unaware of you or dazed) | +1 penetration on an exposed creature |
| Artificer | Lampwright | Baseline | 0/1/1/2/1 | Lamp (6): set a lamp on a free tile beside you for 60 turns. It lights radius 4. Every 5 turns it either burns the nearest hostile within 3 for 1 or mends the hero's worst part by 1 if within 3, in turn. One lamp at a time | Salvage costs 1 |
| Artificer | Glasswright | Craft two different recipes and mod one item | 0/2/0/2/1 | Burning glass (5): in daylight or within a light, focus a lens on a tile in sight within 5: anything flammable there catches fire | Torches and lamps you carry light 1 tile further |

Every action uses the existing SystemPowers energy and max cast, is refused in before_action with a
reason (so a refusal costs no time), and records a deed. All numbers are first-pass values.

## Qud
Qud has no classes: you pick a calling or caste at creation and spend skill and mutation points at
each level. Classes earned by deeds at level 5 are one of CLAUDE.md's stated differences (LitRPG
growth) and get their own qud-parity row. Root and Flurry take Qud's cooldown idea (a per-target
wait) rather than "once a fight", since the grid has no fight boundary.

## Approaches considered
- **A path feed (chosen)**: a content table maps deed types and conditions to path kinds; one system
  file reads each new deed after an action. One place to add a class rule; no deed code changes.
- Record path entries at each deed site: simpler per site, but spreads class logic over 40 call
  sites and breaks "one system per file".
- Read class rules straight from zone deed logs: zone logs are per zone and saved per zone, so a
  class would depend on which zones are loaded.

## Left to the builder
Hover and log wording, the panel layout, which tile the lamp picks when several are free.
