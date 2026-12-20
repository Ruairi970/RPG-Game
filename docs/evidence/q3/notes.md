# Q3 Bones 1 evidence (2026-12-20)

Automated screenshots only (xvfb, Compatibility renderer via `--rendering-driver opengl3`, because this
container has no Vulkan). No human has played this yet. Placeholder pixel art.

- church_bay_morning.png: Church Bay from 05:58 after 30 waits (06:28). Cathal walked from his doorway
  to the slip on his own schedule; the hover panel shows him "Islander: wary", "Next: Mending nets." and
  the combat line for a blow ("Fists: PV 1 against torso AV 0: 1 hit of 3 damage"). A rock lies on the
  ground to the right.
- church_bay_ram.png (recaptured after the review fixes, nothing staged): from 08:00, 47 waits (08:47).
  The System ram left its field at 08:30 on its own daily round and came down toward the harbour (right
  edge, partly behind the hover panel). Cathal saw it at 08:45, left the slip and shows "Next: Flees
  toward home."; his next step is marked in yellow.

Commands: `xvfb-run -a -s "-screen 0 1280x720x24" $GODOT --path . --rendering-driver opengl3
--resolution 1280x720 res://scenes/iso_zone.tscn -- --minute=358 "--actions=wait:30;hover:7,17"
--shot=<png>` and `-- --minute=480 "--actions=wait:47;hover_on:cathal" --shot=<png>`.
