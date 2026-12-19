# Plugin routing table

Plugins in use: thinking, game-design, engineering, devops (testing and build agents only), ui-ux, art,
audio, scope-guardian, juice, accessibility, narrative, level-design, technical-art, ai-systems,
procedural, user-research.
Not used: product, marketing, operations, strategy, certification, multiplayer, social-systems,
web-games (unless a browser build is chosen).

Plugin agents are called with their plugin prefix (for example `game-design:mechanics-architect`) and
commands as `/plugin:command` (for example `/game-design:loop-check`).

| When | Use | Output kept |
| --- | --- | --- |
| Any new feature idea mid-milestone | `/scope-guardian:scope-check` with the 5 pillars | Verdict line in docs/decisions.md |
| End of every milestone | `scope-guardian:scope-guardian` agent with `/scope-guardian:scope-report` | docs/evidence/M#-scope.md |
| Design gate (M1, M3, M4) | `game-design:verify-design` agent on the changed design files | Findings fixed or logged |
| Code gate (every milestone) | `engineering:verify-implementation` agent: code against docs/design | Findings fixed or logged |
| Core loop health (M0, M3, M6) | `/game-design:loop-check` | docs/design/loop.md appendix |
| Rules core architecture (M1) | `engineering:architecture-sage`, then `/engineering:tech-spec` | docs/design/tech-spec.md |
| Test strategy (M1, once) | `devops:test-automation-lead` or `/devops:test-strategy` | docs/design/testing.md |
| CI and export builds (M1, M6) | `/devops:pipeline-spec`, `devops:build-engineer` | .github/workflows, docs/design/build.md |
| Evidence and offer system (M1, M4) | `game-design:systems-weaver`; `game-design:balance-oracle` for dominance | growth.md revisions |
| Bloodlines and evolutions (M4) | `game-design:mechanics-architect`; `/thinking:devils-advocate` on each fork | bloodlines.md |
| Breaking sameness in builds (M4) | `/thinking:what-if`, `/thinking:reverse`, `thinking:mash-up-maven` | Ideas list, max 10 |
| Enemy intents and behaviour (M2, M3) | `ai-systems:behavior-architect`, `/ai-systems:npc-spec` | Enemy spec per type |
| Rooms and district (M2, M3) | `/level-design:encounter-spec`, `/level-design:pacing-curve`, `level-design:spatial-designer` | docs/design/district-01.md |
| Seeded room states (post-M6) | `/procedural:seed-system`, `procedural:constraint-designer` | procedural.md |
| Settlement economy (M3) | `game-design:economy-designer` | settlement.md costs table |
| System notices, Omens, field report text (M3, M4) | `narrative:lore-builder`, `/narrative:world-bible` (once) | world-bible.md, notice style guide |
| Creator, HUD, offer screen (M2, M4) | `ui-ux:interface-artisan`, `/ui-ux:wireframe`, `ui-ux:onboarding-guide` | wireframes in docs/design/ui/ |
| Hit feel (M2, M5) | `/juice:juice-recipe` per action, `/juice:juice-audit` at gate | Juice checklist per action |
| Art direction (M5) | `/art:style-brief`, `art:art-director`, `/art:asset-list` | art-style.md, asset list |
| Animation and shaders (M5) | `/technical-art:animation-spec`, `/technical-art:shader-brief` | tech-art.md |
| Audio (M5) | `/audio:audio-brief`, `audio:music-director` for the adaptive motif, `/audio:sfx-list` | audio.md, SFX list |
| Accessibility (M4 plan, M6 audit) | `/accessibility:a11y-plan`, then `/accessibility:a11y-check` | a11y.md |
| Playtests (M2, M4, M6) | `/user-research:playtest-plan`; `user-research:ux-analyst` on Ruairi's notes | docs/evidence/playtests/ |
| Hard decisions | `/thinking:pre-mortem`, `/thinking:second-order`, `/thinking:bias-check` | One paragraph in decisions.md |

---
