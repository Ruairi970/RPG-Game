# Q5 Bones 3 evidence

What these are: automated screen captures (xvfb + Godot 4.7.1, opengl3, 1280x720), taken
2026-12-20 with dev flags. No one has played this build yet; nothing here is a playtest.
Fun and feel are for Ruairi to judge.

| File | Shows |
| --- | --- |
| 01-05_creation_*.png | The creation screen in Qud's order: origin, archetype (Artificer locked, with why), body and traits with the budget, point-buy (2 to 8) with what each number does, summary. |
| 06_fire_preview.png | F takes up the sling, L loads it; fire mode hover says what the stone would hit. |
| 07_salt_rite.png, 07b_secret_bought.png | The salt rite with Siobhán; buying her secret puts it in the log and pays 25 XP. |
| 08_sense_cache.png, 09_cache_found.png | "You sense something here" beside the hidden cache; Search finds the hatchet. |
| 10_map_terrain.png | The world map shows travel time from terrain (grass 30 at Church Bay). |
| 11-12_unaware_shot*.png | The nearly blind seal bull, shot unaware: the crit is shown before the shot; once hurt it hunts you, so the next shot is no crit. |

Automated: `test/rules/q5_gate_test.gd` plays the whole Q5 run (creation, sling shot, rite and
secret, hidden cache, an unaware cleave that severs the ram's foreleg, an unaware sling crit,
terrain travel, dawn restock). Full suite: 192 test cases, 0 failures.

Found by the gate and captures and fixed test-first: the round in a loaded sling was left
behind on a zone change; sling crits left no crit deed; a creature you hurt stayed "unaware"
of you, so every shot was a crit.

Phone clip: /mnt/project-files/evidence/q5/q5_walkthrough.mp4 (a slideshow of these stills,
4 seconds each; not a recording of play).
