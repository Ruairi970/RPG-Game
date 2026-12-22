# Review: advice on building a Qud-like game with Claude

Ruairi pasted a Google AI summary on 2026-12-22 and asked for its claims to be checked and the valid
ones put into the development rules, staying on Godot. Checked the same day against developer
interviews, the Caves of Qud wiki, the Godot docs, Anthropic's docs, and this repo (main at 65ffc75).

Verdicts: **Adopt** (new rule), **Have it** (already true here), **Adapt** (right idea, wrong detail
for us), **Reject**, **Ask Ruairi** (it would change what the game includes).

| Claim | Verdict | What the evidence says |
| --- | --- | --- |
| Don't ask for the whole game at once; build one system at a time | Adopt | Anthropic saw agents "attempt to one-shot the app" and moved to one feature at a time [1]. We split by milestone; the rule now covers each system inside one. |
| Use an ECS | Adapt | Qud composes objects from parts that talk through events [2][3]. That is composition, not a strict ECS. We have that model. Godot's own team says ECS pays off with tens of thousands of objects [4]; we run one zone, one turn at a time. |
| Keep data in JSON or YAML, not in code | Adapt | Keeping it external is right: Qud uses XML blueprints [3]. In Godot, Resources give typed fields, built-in loading, an editor and text files that diff well [5]. We use them, but maps, people and factions are still constants in code (docs/ARCHITECTURE.md, Known debt). |
| Start with ASCII so effort goes into simulation | Adapt | The useful part is separation. Bucklew runs Qud's game logic on its own thread, apart from the display [2]. Our rules already run and test without a screen. The HD-2D look is Ruairi's decision. |
| Energy-based turns and field of view | Have it | Qud uses quickness and action costs [6]. Built in Q3, without the random 10% variation. |
| Replace the HP bar with a limb tree | Have it | Qud itself keeps one HP pool; its limbs matter for gear, movement and severing. Our wounds per part are Ruairi's choice, closer to Cataclysm. Severing is in; regrowth is planned for Q8. |
| Physics and materials: fire, water, acid, freezing | Have part, Ask Ruairi | Qud gives objects flame, freeze and vapour temperatures and conductivity [3]. Q6 is building liquids, fire and lightning. Acid, freezing, and fire that burns items or terrain are not planned. |
| Procedural faction matrix | Adapt | Reputation and personal opinions with reasons are in (Q4). Core factions are authored data in Qud, not generated. Ours should move from code into content. |
| Markov chains or grammars for histories and names | Adopt later (Ruairi 01:12: after the hub) | Real, but two different tools. Qud's sultan histories use random events and a replacement grammar [7]; Markov chains write its books and graffiti [8]. We have neither. |
| Ban placeholders and stubs | Adopt | Anthropic's evaluator found features that were "stub-only" [9]. We had no rule. A search found no TODOs in rules/ or game/ today, and a test now keeps it so. |
| Write systemic rules, not scripted events | Adopt | It matches Qud's design, where any object can carry any part. An audit found no rule in rules/ that singles out a creature or person, apart from the place setup in zones.gd. |
| Keep an ARCHITECTURE.md | Adopt | Anthropic's long-running setup relies on files that carry state between sessions [1]. |
| Paste it into each new chat | Reject | Claude reads the repo's CLAUDE.md at the start of every session [10]; that file now points to ARCHITECTURE.md. |
| Use Python and libtcod, because Claude knows it best | Reject | Ruairi keeps Godot. tcod is maintained [11], but I found no evidence for the claim about Claude's training. Qud itself runs on Unity, and Bucklew put Godot on top of its game thread as an experiment [2]. |

## Missing from the advice
- **A check Claude can run.** Anthropic's docs ask for a check to run and for evidence, not a claim that
  tests pass [12]. We have the headless suite and CI.
- **Enforce what must never slip.** A written rule is guidance; a test or hook applies every time [12].
  The rules a test can check are in test/rules/architecture_test.gd.
- **A reviewer who didn't write the code.** Agents "skew positive when grading their own work" [9]. The
  working loop in docs/design/plugins.md already has an independent check.
- **Short rules.** Aim for under 200 lines in CLAUDE.md [10]. Detail goes in docs/.

## Limits
The interview [2], and most other pages, were read through a fetch tool that returns summaries and short
quotes, not in full. "Core factions are authored" and Qud's single HP pool come from the project's own
Qud deep dive and general knowledge of the game, not a page read for this review.

## Sources
1. https://www.anthropic.com/research/effective-harnesses-for-long-running-agents
2. https://softwareengineeringdaily.com/wp-content/uploads/2025/01/SED1801-Caves-of-Qud.txt
3. https://wiki.cavesofqud.com/wiki/Modding:Objects
4. https://godotengine.org/article/why-isnt-godot-ecs-based-game-engine/
5. https://docs.godotengine.org/en/4.7/tutorials/scripting/resources.html
6. https://wiki.cavesofqud.com/wiki/QN (via docs/research/caves-of-qud-deep-dive.md)
7. https://pcgworkshop.com/archive/grinblat2017subverting.pdf
8. https://wiki.cavesofqud.com/wiki/Markov_chain
9. https://www.anthropic.com/engineering/harness-design-long-running-apps
10. https://code.claude.com/docs/en/memory
11. https://pypi.org/project/tcod/
12. https://code.claude.com/docs/en/best-practices
