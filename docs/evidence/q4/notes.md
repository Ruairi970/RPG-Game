# Q4 Bones 2 evidence (2026-12-20)

Automated screenshots only (xvfb, Compatibility renderer via `--rendering-driver opengl3`, because this
container has no Vulkan). No human has played this build yet. Placeholder pixel art. Positions marked
"staged" were set with the dev-only `place:` action so one still can show one moment; everything
else ran through the rules.

- 1_harbour_start.png: a new game at Ballycastle harbour, 07:50. The System's message about the light
  over Rathlin, the introduction quest line, 12 aetherium. Hover on a rail hound (off screen) shows its
  body, intent and the blow you would land.
- 2_maren_in_the_ticket_office.png: hero staged inside the ticket office beside Maren; clicking her
  opened the numbered talk panel. "Will you come with me?" is greyed out with the reason (0 of 50).
- 3_rowed_to_church_bay.png: hero staged beside the currach, then `row`: 90 turns pass (09:20), the
  journal ticks "Cross the Sound", first-visit experience, and the quest line moves on to Brockley.
- 4_siobhan_trades.png: hero staged by the Boathouse; talk, then "Let's trade.": each price says why
  (worth 6; Siobhán is wary of you (0), so x1.5).
- 5_brockley_warden.png: hero walked off Church Bay's west edge (staged at the edge) into Brockley.
  Hover on the stone warden: it notices you only within 4 tiles, goes after noise, guards the heart.
- 6_heart_claimed.png: started at Brockley with the warden staged away; standing on the heart and
  claiming it.
- 7_world_map.png: M at Brockley after walking in from Church Bay: Church Bay is known but greyed
  out because something hostile is in sight.
- q4_walkthrough.mp4 (project files only): the seven stills as a slideshow, 4 s each.

The whole run (free Maren, row, strike Cathal, buy a spear, give it to Maren who wields it, kill
Cathal, save and load in Brockley, claim the heart, travel back and hear Siobhán speak of him) is
the automated test `test/rules/q4_gate_test.gd`, not a playtest.

Ruairi's feedback on the Q3 clips (2026-12-20 10:20, human feedback): the System ram killing Cathal
if you wait is "fine for a testing build", to be developed further after pre-production.

Commands: `xvfb-run -a -s "-screen 0 1280x720x24" $GODOT --path . --rendering-driver opengl3
--resolution 1280x720 res://scenes/iso_zone.tscn -- [--zone=Z --minute=M] "--actions=..." --shot=<png>`
with the actions shown in each line above (for example `place:hero:7,1;row`).
