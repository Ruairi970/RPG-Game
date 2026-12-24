# Q8.1 evidence: classes on the grid

Stills from the real window (Xvfb, Godot 4.7.1, opengl3), staged with dev flags (`--actions`,
including `xp:400` to reach the gate). They are captures, not a play-through.

- 01_gate_panel.png: a Wildcaller reaches level 5; the System panel offers Rootbinder (always) and
  shows Stormcaller locked, with its hint and "0 of 2".
- 02_root_hover.png: after choosing Rootbinder, V and pointing at the System ram: "Root (5 energy):
  System ram's next action waits one more turn."
- 03_lamp_at_night.png: a Lampwright sets a lamp at 22:34; it lights the tiles around it.
- 04_gate_panel_after_fixes.png: the shorter panel (an Artificer at the gate) now ends above the key bar.

Seen in the captures: the status line said "level 5 Wildcaller" after choosing a class; it now
names the class (fixed with a test).

## Worker play-through (real window, normal keys and mouse)

A worker played Q8.1 through the running game under Xvfb with xdotool (36 screenshots in the
project's evidence folder, evidence/q8/playtest/). Direct observation by an agent, not a human
playtest. What worked: the gate panel opened in play, Rootbinder, Chain Guard and Lampwright
worked, Wake Duelist and Glasswright were earned by play, and F5/F9 kept the class.

Fixed after it (each with a test): Marked kills now count for Stormcaller; Mark's log names its
1 damage; the key bar shows the class's Salvage cost; replacing a lamp says the old one goes out;
step keys do nothing under the System panel; the panel is shorter; new path entries are told in
the log. A code review found the lamp cancelling shown attacks, the uncapped Counter store, energy
not refreshed after a level-up, Detonate splashing the hero, and spoils credited for others' kills;
all fixed.

Not fixed here (older, or balance for Ruairi): crafting then taking apart nets free timber; Mark and
arrows disagree on line of sight; the log can show a result before its cause; Hold's log line
shows the blow before Hold reduced it; energy rarely limits the class actions; kills at the gate
give no XP (levels wait, as designed); salvaging a lamp names it "Lamp 2" and adds only scrap.
