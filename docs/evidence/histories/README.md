# Generated histories: evidence

Automated: `scripts/test.sh` 390 of 390 (history_test 20, lore_test 10, histories_screen_test 8,
histories_gate_test 1). Captures: real window (Xvfb, opengl3, 1280x720) with dev flags, world seed 5.
These are stills taken with `--actions` staging, not a play-through.

| Still | What it shows |
| --- | --- |
| 01_carving_read.png | A carved stone at Brockley read into the log in its people's voice, +25 XP |
| 02_second_stone_other_people.png | The second Brockley stone, another people's boast |
| 03_journal.png | The journal (J): fragments oldest first; a founding (year 3) and the conquest of the same place (year 29) |
| 04_relic_sensed.png | Beside the hidden relic at the East Light |
| 05_relic_story.png | The relic found by searching and picked up; its making told; its own name kept |
| 06_rite_old_story.png | Cathal tells an old story in the salt rite |

Found in the first captures and fixed with tests: a stone told another people's boast
(test_a_stone_tells_only_its_own_people_s_boasts_in_their_voice); the relic's name was lowercased
(test_the_relic_keeps_its_capital_when_found_and_picked_up); the end-of-the-world chronicle began a
sentence in lower case (test_the_integration_chronicle_starts_with_a_capital).

## Worker play-through (2026-12-24, real window, keyboard and mouse)

A worker played the build in the real game window (Xvfb, xdotool) with no test hooks. Its 21
screenshots are in the project files (evidence/histories/playtest/). What it found, and what
happened to each:

- Fixed: one stone could be read again and again for a new carving and 25 XP each time (it reached
  1425 XP at level 5). Each stone now holds one carving.
- Fixed: the XP line said "next level at 500" while levels were held at the class gate.
- Fixed: the salt rite's share list ran off the screen and shares at a full balance did nothing.
- Fixed: arrow keys walked the hero while the rite panel was open.
- Fixed: a search that found nothing said nothing.
- Fixed: "For Zedo Gušu the Maker made Mélu" read as one person; it was two names without a comma,
  which is also why one person seemed to have three names.
- Fixed (from the code review): two artifacts could share one name.
- Not fixed yet: the journal panel covers part of the status and log; stones are drawn as flat
  slabs (graybox); "YOU HAVE DIED" sits under the log; nothing marks the way from Church Bay to
  Brockley. The relic was not reached in the play-through; its difficulty is now 8.
