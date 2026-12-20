# Q3 island hub: specialist passes

Planning passes run 2026-12-20 with the vendored gamedev commands (docs/design/plugins.md), applied
inline in the session. They are design reasoning, not playtest results. The design they fed is
docs/superpowers/specs/2026-12-20-island-hub-design.md.

## 1. Loop check (`/game-design-loop-check`)

```
Goal (what's next panel: warnings, sites, class gate)
  -> Action (pick site and route by tide, play it; or stay and defend)
  -> Reward (100 XP and a mark once per site, salvage, a rescued survivor, a cleared source)
  -> Investment (build on tiles, cultivation ranks, beds and needs)  -> next morning
```

| Part | Rating | Notes |
| --- | --- | --- |
| Goal clarity | Adequate, Strong with the panel | Without an always-visible next-goal list the day clock is aimless. The panel is required, not polish. |
| Action engagement | Strong (from Q2) | Grid fights with shown intents. Risk: incursions on one map repeat; vary beaches and raiders. |
| Reward | Adequate | XP is once per site, so salvage and survivors carry the repeat value. Rewards are tied to deeds. |
| Investment | Strong if layout matters | Only if buildings change fights and routes; a pure stat building would break it. |

Sustainability: repetition tolerance medium; variation from tide, beach, sources and survivors' needs.
Natural exits: dusk save at the end of every day.

Recommendations (all taken into the design)
1. An always-visible what's-next panel (5.1).
2. Every building names the mainland problem it answers and previews its effect at the tile (5.4, 5.12).
3. The tide is a trade-off once the dock exists, not a permanent gate (5.6).
4. Clearing a site ends its incursions, so outings are also defence (5.8).
5. Survivors are specific people with a need and a gift (5.7).

Risk carried forward: sites are hand-built and pay XP once, so reaching level 12 needs at least 11
sites plus the claim. Q3 ships 4; the count is a Q4/Q5 content budget item, not a Q3 problem.

## 2. Level brief: the island (`/level-design-level-brief`)

| Attribute | Value |
| --- | --- |
| Duration | Claim fight 5-8 minutes; the island is then home for the whole game |
| Difficulty | Easy (claim), Medium (defences) |
| Primary mechanic | Luring and positioning around a slow sound hunter; later, terrain you place |
| Level type | Hub |

Concept: a small tidal island with a ruined priory whose yard well became a place of power when the
System arrived. You claim it first and defend it afterwards, on the same tiles.

Core experience: feel relief and ownership (claim), then responsibility (people living there). Learn
that the map you build is the map you fight on. Memorable moment: the first incursion walking into a
barricade you placed that morning.

Flow: Setup, cross the causeway at low tide; Development, explore the yard, see the warden on the
heart; Climax, lure it off with noise or beat it; Resolution, the heart lights, the build mode opens.

| Space | Type | Purpose |
| --- | --- | --- |
| Causeway foot | Corridor | Arrival; later a landing beach and the low-tide route |
| Priory yard | Arena | The heart; later the meditation stone |
| North beach | Open | Main landing for hound raids |
| East rocks | Choke | Rock pools (shallow water) slow raiders |

Teaching moments: tide strip (before crossing), noise lure (claim fight, reusing bell garden learning),
build preview (first morning).

## 3. Pacing curve, first 10 days (`/level-design-pacing-curve`)

```
HIGH   |        x           x
       |   x        x    x      x
MEDIUM |      .   .   .       .
LOW    | .                .
       +--------------------------
        D0 D1 D2 D3 D4 D5 D6 D7 D8 D9
```

| Day | Beat | Intensity (1-10) | Notes |
| --- | --- | --- | --- |
| 0 | Platform fight, cross, claim the heart | 6 | Teaches grid, tide, lure |
| 1 | First build morning; bell garden outing | 5 | Dev rescued |
| 2 | High tide, no dock: home day; first warning shows | 2 | Shelter placement matters |
| 3 | Harbour outing | 6 | Maren rescued |
| 4 | First hound raid on the north beach | 7 | Stay or go is the first real dilemma |
| 5 | Dock built; high-tide boat outing | 5 | Smaller pack |
| 6 | Clear the platform: hound den source ends | 7 | Outing as defence |
| 7 | Sea raid (cannot be cleared) | 6 | Barricades and beds tested |
| 8-9 | Free choice; class gate near level 5 | 3-6 | Ruairi playtest window |

Rule: never two 7s in a row; every high beat is followed by a home or low day.

## 4. NPC specs (`/ai-systems-npc-spec`, short form)

Maren, ferry mechanic. Ally, non-combatant, unique. Wants to get the boat running again; fears open
water at night. Idle: works at the dock or her bed. Reactions: incursion warning, moves to bed; raider
adjacent while camping, flees one tile per turn toward the nearest bed. Gift and need as in 5.7.
Line: "Tide's out at dawn. If you're going, go light."

Dev, pharmacy student. Ally, non-combatant, unique. Wants quiet and supplies; fears noise (a nod to the
bell garden). Need: a bed not next to a barricade. Gift as in 5.7. Line: "Bandages are done. Try not
to need them."

Raiders (incursion behaviour). Enemy. Tag `raids`: target the nearest working building or camping
survivor by path length, ties broken by a fixed tile order; switch to the hero only if the hero blocks
the path. Show intent like every enemy. Flee threshold: none (deterministic, Q1 rules).

Heart Warden. Enemy, unique, claim fight. Slow (speed 2), heavy strike, `hunts_sound`. Off the heart
tile for one full turn while you stand on it means the claim happens without killing it.

## 5. Pre-mortem (`/thinking-pre-mortem`)

It is the Q3 review and the hub failed. Why:

| Failure mode | Likelihood | Impact | Priority |
| --- | --- | --- | --- |
| The day clock feels like a chore: mornings of menu clicks before the fun | High | High | 1 |
| Layout does not matter in practice: one dominant arrangement | Medium | High | 2 |
| Save bugs: double rewards or lost islands on reload | Medium | High | 3 |
| Incursions feel like a tax when away | Medium | Medium | 4 |
| Scope: hub screen, build mode, two fight kinds and a calendar overrun the milestone | High | Medium | 5 |

Prevention
1. Chore: mornings need no mandatory step; "go" is one click from the hub; the panel shows what changed
   overnight. Early warning: Ruairi's playtest notes on morning length.
2. Dominant layout: a test with two layouts and two schedules must give different winners; raiders come
   from three beaches.
3. Saves: reward-once checks keyed by site id, a reload test, temp-file writes.
4. Tax: warnings 3+ days ahead, damage only (repairable), the away result explained on return.
5. Scope: build in rules-first slices with tests; the screen is the last slice; cut list in section 6.

## 6. Scope check (`/scope-guardian-scope-check`)

| Pillar | Supports? | Reasoning |
| --- | --- | --- |
| 1 Earned | Partial | Defence and rescue deeds feed the journal; powers still come from classes |
| 2 Real stakes | Yes | People on the island and incursions give long-term pressure |
| 3 Puzzles with teeth | Yes | Defences use the Q1 grid rules on terrain you placed |
| 4 Hub is a decision | Yes | The point of the milestone |
| 5 Deep but readable | Yes, if hover coverage holds | Panel and previews explain each choice |
| 6 Recognisable world | Partial | Tidal island and harbour are real kinds of places |

Cost: high dev effort (new rules module, two new maps, hub screen). Hidden costs: save migration,
hover text for every new thing, tuning numbers without playtests. Maintenance: medium.

Verdict: REDUCE, then APPROVE. Cut from the first ask: weather, building upgrades, more than two
survivors, more than two incursion sources, a mainland map, survivor dialogue beyond one line each.
Cut order if the milestone runs long: watch fire, then the sea source's growth, then moving buildings.
