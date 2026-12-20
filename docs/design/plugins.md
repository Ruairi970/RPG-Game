# Specialist plugins: how this project uses them

Source: sponticelli/gamedev-claude-plugins (MIT), vendored at a pinned commit into `.claude/agents/`
and `.claude/commands/` by `scripts/sync_gamedev_plugins.py`. Licence: `.claude/GAMEDEV_PLUGINS_LICENSE`.
Why vendored: cloud project threads don't load third-party plugin marketplaces, but they do load a
repo's `.claude/agents` and `.claude/commands` (checked against the Claude Code docs, 2026-12-19).

They are prompt files: advisors and document templates. They do not build or run the game, and they
cannot judge fun. Everything they produce is a hypothesis until tests or Ruairi's play say otherwise.

## Names
Every name carries its plugin as a prefix, so nothing collides:
- command `/game-design-loop-check` is `.claude/commands/game-design-loop-check.md`
- agent `game-design-mechanics-architect` is `.claude/agents/game-design-mechanics-architect.md`

## How to run them
- **Command (cheap, default).** In a thread that has loaded the repo, type it as a slash command. If a
  session started before the files existed, read the command file and follow it inline: same result,
  same cost. Give it the pillars from CLAUDE.md and the files it is about.
- **Agent (costly, cold start).** Only for an independent critique or a bounded specialist question.
  Use the agent by name if the session lists it; otherwise start a general-purpose agent whose brief is
  the agent file plus: file paths, the pillars, the exact question, "verdict plus at most 5
  recommendations". At most 4 agent consults per milestone unless Ruairi asks for more.
- Not vendored (poor fit): product, marketing, operations, strategy, certification, multiplayer,
  social-systems, web-games. Add one by editing PLUGINS in the script.

## Every milestone (the working loop)
1. **Plan.** `superpowers:brainstorming` on the milestone goal, then `/thinking-pre-mortem` and
   `/scope-guardian-scope-check` against the pillars. Write the plan with `superpowers:writing-plans`
   into `docs/plans/<milestone>.md`. Ruairi can read it before code starts.
2. **Specs.** The milestone's specialist commands below write or update the design file it names.
3. **Build.** `superpowers:test-driven-development`: a failing test first, then the rule, in small steps.
4. **Check.** `/engineering-code-review` on the diff, then one `engineering-verify-implementation`
   agent (code against docs/design). Visual milestones also get `design:design-critique` and
   `design:accessibility-review` on the screenshots, or `/accessibility-a11y-check`.
5. **Close.** `/scope-guardian-scope-report` into `docs/evidence/<milestone>/scope.md`; STATE.md;
   ask Ruairi before the next milestone.

## By milestone
| Milestone | Specialist commands | Agent consult (if needed) | Output |
| --- | --- | --- | --- |
| Q3 island hub | `/game-design-loop-check`, `/level-design-level-brief` (island and crossing), `/level-design-pacing-curve` (outings), `/ai-systems-npc-spec` (incursions, survivors) | `game-design-economy-designer` (hub costs), `game-design-systems-weaver` (hub, cultivation and outings) | docs/design/hub.md, docs/design/sites/ |
| Q4 Qud/Cataclysm depth | `/level-design-encounter-spec` per site, `/procedural-constraint-rules` (route fairness), `/thinking-what-if` and `/thinking-devils-advocate` on class and mutation forks | `game-design-balance-oracle` (dominant builds), `game-design-mechanics-architect` (terrain and items) | progression.md, tactics.md, docs/design/items.md |
| Q5 later decisions | `/thinking-second-order` on specialisation and evolution, `/narrative-narrative-brief` (finale) | `game-design-verify-design` on the changed design files | progression.md, docs/design/finale.md |
| Q6 look, sound, first hour | `/art-style-brief`, `/art-asset-list`, `/technical-art-shader-brief`, `/technical-art-animation-spec`, `/audio-audio-brief`, `/audio-sfx-list`, `/juice-juice-recipe` per action then `/juice-juice-audit`, `/ui-ux-wireframe`, `/accessibility-a11y-plan` then `/accessibility-a11y-check`, `/user-research-playtest-plan` | `art-art-director`, `ui-ux-onboarding-guide`, `user-research-ux-analyst` on Ruairi's playtest notes | art-direction.md, docs/design/audio.md, docs/design/ui/, docs/evidence/playtests/ |
| Any time | `/thinking-bias-check`, `/thinking-first-principles` on hard calls; `/engineering-tech-spec` before a big rules change; `/devops-test-strategy` if the test suite needs restructuring | `engineering-architecture-sage` for a structural change | docs/decisions.md |
