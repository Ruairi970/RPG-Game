# Milestone kickoff prompt

Paste this to start a milestone; fill the braces from milestones.md.

```markdown
Start milestone {M#: name}.

Read CLAUDE.md, docs/STATE.md and only these design files: {list}. Check the repo state and run the
existing tests first; record any pre-existing failures in STATE.md.

Goal: {one sentence of player-facing outcome}
In scope: {bullets}
Out of scope: {bullets}
Gate (all must be shown, with evidence paths):
- {gate check 1}
- {gate check 2}

Process:
1. Post a plan of at most 10 steps and the files you will own. If the plan changes a pillar, a non-goal,
   the stack or the save format, stop and ask me.
2. Run the plugin consults listed for this milestone in docs/design/plugins.md, then build.
3. Work in small runnable steps with tests. Keep STATE.md current so any session can resume.
4. At the end, run the gate checks and the verify agents for this milestone, fix what they find within
   scope, and report: what is playable, how to launch it, a seed to try, checks actually run, what I
   should play-test and the two questions I should answer before the next milestone.

Do not start the next milestone without my approval.
```
