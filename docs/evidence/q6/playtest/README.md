# Q6 play-through, 2026-12-23

An agent played the real game window for about 65 minutes (Xvfb, mouse and keys through
xdotool; no dev flags or test hooks), on Ruairi's instruction of 2026-12-23 to test every finished
pull request the way a player would. This is an agent play-through, not a human playtest, and it
does not judge fun.

Fixed on PR 9 (test/game/playtest_fixes_test.gd, each seen failing first):
- A saved game could not be resumed: the first screen now offers "Continue your saved survivor",
  closing the window saves, and the key bar names F5 save and F9 load.
- Text panels swallowed clicks and pointing (the hover panel, the creation screen's labels over
  the attribute buttons). Checked again by hand in the window: the + button raises Strength.
- Burnt-out and lit torches, and what a flask holds, now show on their pack line; differing ones
  no longer share a line.
- Filling and pouring now say so in the log.
- A death is told after the blow that caused it.
- Gossip named a dead killer by its raw id ("system_ram").

Slow spots fixed the same way (each test seen failing first):
- The arrow keys and the number pad now step the way the screen shows (Up is up the screen).
  Checked by hand in the window: two Left presses moved the survivor two tiles left.
- Shift+Space waits up to an hour and stops when a hostile comes into sight, you are hurt or
  anything is logged. Checked by hand: beside the stone warden it refuses and says why.
- The same log line again folds into the last one with a count ("(x3)").

Reported, not changed (left for Ruairi): see the thread report. Screenshots 01-08 are the agent's.
