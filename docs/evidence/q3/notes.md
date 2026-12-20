# Q3 Bones 1 evidence (2026-12-20)

Automated screenshots only (xvfb, Compatibility renderer via `--rendering-driver opengl3`, because this
container has no Vulkan). No human has played this yet. Placeholder pixel art.

- church_bay_morning.png: Church Bay from 05:58 after 30 waits (06:28). Cathal walked from his doorway
  to the slip on his own schedule; the hover panel shows him "Islander: wary", "Next: Mending nets." and
  the combat line for a blow ("Fists: PV 1 against torso AV 0: 1 hit of 3 damage"). A rock lies on the
  ground to the right.
- church_bay_ram.png: from 07:00, 12 waits, then the System ram was **placed by a dev action**
  (`place:system_ram:11,15`, staging only; in play it stays in its field until it sees someone), then 2
  waits. Cathal has left the slip and shows "Next: Flees toward home."; the ram's next step is marked in
  yellow and it shows "Moves toward Cathal" on hover.

Commands: `xvfb-run -a -s "-screen 0 1280x720x24" $GODOT --path . --rendering-driver opengl3
--resolution 1280x720 res://scenes/iso_zone.tscn -- --minute=358 "--actions=wait:30;hover:7,17"
--shot=<png>` and `-- --minute=420 "--actions=wait:12;place:system_ram:11,15;wait:2;hover_on:cathal"
--shot=<png>`.
