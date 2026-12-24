# Q7 play-through (2026-12-23)

An agent played the Q7 build (PR 10) through the real window only: Xvfb at 1280x720, Godot 4.7.1
with opengl3, driven by xdotool mouse and keys, no dev flags or test hooks. Ruairi asked for this pass
on every finished PR. This is an agent's play-through, not a human playtest; it cannot judge fun.

How far it got: created a Breaker, crossed to Church Bay, walked to Brockley, lured the stone warden
away with a noisemaker and claimed the heart; took apart all three salvage pieces; built a shelter, a
stockpile and a workbench; tested refusals; slept from 18:23 to 06:00 (+2 a part); brought Cathal to
live in the shelter. No SCRIPT ERROR lines, no crash. It could not test dawn work, the infirmary or
the forge, because the island's salvage gave only 5 timber, 2 cloth and 1 scrap iron.

Screenshots kept here: salv.png (salvage yields), 222.png (workbench unaffordable), 228.png
(stockpile hover without contents), 234.png (a resident can't be asked to leave), 241.png and
242.png (sleep and the morning), 254.png (trade list off screen), 266.png (take-down log).

| # | Finding | Fixed |
| --- | --- | --- |
| 1 | The island's salvage can't pay for the hub | Yes: a fallen mast (Church Bay), driftwood and a tumbled byre (Brockley), a rusted gate (East Light); 11 timber, 4 cloth, 3 scrap iron, 1 leather. test_the_island_salvage_pays_for_every_building_and_a_days_work |
| 2 | Someone living at the hub can't be asked to follow or leave | Yes: "Move out of the shelter..." and "Will you come with me?" are offered |
| 3 | A stockpile's hover doesn't say what it holds | Yes: "Holds: 1 cloth." |
| 4 | Taking a building down doesn't say what came back | Yes: "1 timber comes back; what it held is on the ground" (no confirm click; ruling) |
| 5 | "Live here" isn't told in the log | Yes |
| 6 | A resident's day reads "about the hub" | Yes: "doing odd jobs about the hub" |
| 7 | Cathal seemed to stall after his shelter came down | Not fixed: a follower's own day uses his home zone's tiles (pre-Q4 behaviour) |
| 8 | Nothing points the player to salvage | Yes: the build panel says to take apart driftwood and wrecks |
| 9 | The salvage hover repeats itself | Yes |
| 10 | The trade list runs off the screen | Not fixed (from Q5) |
| 11 | Cathal still warns of the ram once it is dead | Not fixed (Q4 conversation) |
| 12 | Map numbers change with where you are | Not fixed (by design: the list is of places you can reach) |
