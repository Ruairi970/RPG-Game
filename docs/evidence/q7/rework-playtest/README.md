# Q7 rework play-through (2026-12-24)

Ruairi's rule: a testing pass in the environment a human player has, after each finished PR. The
real window was played (Xvfb at 1280x720, Godot 4.7.1 with opengl3, driven by xdotool keys and mouse,
screenshots with `import`; no dev flags or test hooks). A worker started it and was cut off by a usage
limit after creating a Breaker, rowing to Church Bay and killing the ram; I carried on from its running
game. Save files were read only to find tile positions. This is an agent's play-through, not a human
playtest: it cannot judge fun.

What was played: Cathal shared salt and water and agreed to follow; the driftwood and fallen mast at
Church Bay came apart from the pack; at Brockley the stone warden was fought down (its head broken)
and Ctrl+Space after the fight slept 24 minutes and woke healed (torso 3 to 9); the heart was
claimed; a shelter was pointed at, turned with R and built; Cathal moved into it; the two fences, the
driftwood and the byre came apart; a stockpile and a workbench were built; a padded jacket was taken
apart for cloth; timber and cloth went into the stockpile; Cathal was asked to work the workbench;
Ctrl+Space slept to dawn, and at 06:00 "Cathal makes a torch at the workbench" and the stockpile held
the torch; F5 and F9 saved and loaded with everything in place. No SCRIPT ERROR lines.

Not reached: East Light's salvage, so the infirmary and the forge were not built; a crippled part
healing with a scar; being woken by a hostile; taking down a building someone lives in.

| # | Finding | Fixed |
| --- | --- | --- |
| 1 | Standing beside the stockpile's log stack, the pack offers no "Put it in"; only the crate's own side reaches it (no_put_beside_log_stack.png, put_beside_crate.png) | Yes: beside any tile of a building reaches it. test_you_can_put_things_in_a_stockpile_from_beside_any_part_of_it |
| 2 | Sleeping unhurt at 14:49 woke at 02:49 "after a long sleep", in the dark (afternoon_sleep_wakes_at_night.png) | Yes: a sleep lasts at most a day, so an unhurt sleep always reaches dawn. test_sleeping_unhurt_in_the_afternoon_wakes_at_dawn |
| 3 | The build panel ran past the key bar and its last line was cut off (build_panel_overflow.png) | Yes: a tall panel lifts above the key bar. test_the_build_panel_fits_above_the_key_bar |
| 4 | After a step the camera follows you but the hover text keeps describing the old tile (e.g. "You cannot see this tile" for a tile not under the pointer) | Yes: the hover follows the pointer when the camera moves. test_the_hover_follows_the_pointer_when_the_camera_moves |
| 5 | Pointing at a wall of the shelter says "this is the first bunk" (shelter_built.png) | Yes: the building is named with what it unlocks; "Here:" describes only the bunk, crate or bench under the pointer. test_a_wall_of_a_building_names_the_building_not_one_bunk |
| 6 | The forge's line in the build panel says the glow rule twice | Yes. test_the_forge_says_its_glow_rule_once |
| 7 | The green "fits" footprint is hard to tell from the glow's green ground (footprint_on_glow.png) | Yes: "fits" is now blue |
| 8 | Cathal still warns of the ram after it is dead | Not fixed (Q4 conversation, known) |

## Second pass, by a worker (2026-12-24, 02:45 to 03:10)

A worker played on from the first pass's save, through the real window only, to cover what the first
pass missed. It took apart East Light's salvage, built the infirmary in the glow and the forge
outside it, moved Siobhán in, had both legs crippled by a rail hound and slept them off, took down the
shelter with two people living in it, burned itself with a torch (the second burn killed the hero),
and then, in a new game, was woken and refused sleep by the ram. No SCRIPT ERROR lines.

| # | Finding | Fixed |
| --- | --- | --- |
| 1 | Taking down a lived-in shelter said nothing about its people, who were left in the hub on their home zone's day (Siobhán "minding the Boathouse" in Brockley) (worker_c68.png, worker_c70.png) | Yes: they lose their bed and follow you again, and the log says so. Moving out is now "Will you come with me?". test_people_whose_shelter_comes_down_follow_you_again, test_taking_down_a_lived_in_shelter_says_who_lost_their_bed |
| 2 | A burn was never told in the log, and the hover said "1 a turn" while torso and legs took 3 (worker_c75.png) | Yes: "You burn for 3." and the hover counts the legs. test_a_burn_is_recorded_with_its_damage_and_the_hover_counts_the_legs, test_a_burn_is_told_in_the_log |
| 3 | You could sleep while burning, and the fast-forward skipped most of the burn | Yes: "Can't sleep: you are burning"; and sleep steps a turn at a time while anything is hot. test_you_cannot_sleep_while_you_burn |
| 4 | A healed crippled part's scar never showed (worker_c62.png) | Yes: "leg l 4/4 (scarred)" in the status and hover. test_a_scar_shows_on_the_body |
| 5 | Talk choices 10 and 11 had no key | Partly: 0 picks the tenth; an eleventh still needs the mouse. test_zero_picks_the_tenth_choice |
| 6 | The forge could never be worked: reach was counted to its core tile, 7 steps from the bunk (worker_c37.png) | Yes: counted to its nearest tile. test_work_reach_is_counted_to_the_nearest_tile_of_the_building. The forge's 6 arrows were not seen on screen |
| 7 | Sleeping unhurt at 06:00 slept 24 hours | Yes: unhurt, you can't sleep from 06:00 to noon ("you are rested"). test_unhurt_you_cannot_sleep_away_the_morning |
| 8 | Waking to a hostile didn't say what, and the ram was under the key bar (worker_c88.png) | Yes: "wake to see a System ram to the south-east". test_waking_names_what_you_saw. The camera framing is unchanged |
| 9 | F5 saved a dead survivor, and Continue loaded the corpse | Yes: a dead survivor is not saved (F5 says so; closing the window keeps the last save) and Continue is offered only for a living one. test_a_dead_survivor_is_not_saved |
| 10 | Crippled parts regenerate in about 45 minutes, so the infirmary's dawn mend almost never matters | Decided by Ruairi (card, 17:20): a crippled part now takes about a day of calm, half by an infirmary. test_a_crippled_part_takes_about_a_day_and_heals_with_a_scar |
| 11 | A long hover (Siobhán's feelings) ran under the key bar (worker_c70.png) | Yes: at most 3 reasons, "and N more", and the hover lifts above the bar. test_the_hover_fits_above_the_key_bar |
| 12 | "Cathal falls." was told after the wake line | Yes: a death is told right after the blow. test_a_death_is_told_before_waking |
| 13 | Creation summary says torso 8; the game shows 9/9 | Not fixed (Q5 creation, low) |
| 14 | Lighting your own tile says "You put the torch to it." | Not fixed (Q6 wording, low) |
| 15 | Two torches in a stockpile show as two lines | Not fixed (torches don't stack, low) |

Not reached in either pass: the forge's arrows and the infirmary's dawn mend on screen (both are
covered by test/rules/dawn_work_test.gd), healing near against far from the infirmary on screen
(covered by test/rules/sleep_test.gd), and footprints at the zone edge.
