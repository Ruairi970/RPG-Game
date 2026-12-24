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
