# Q2 evidence (2026-12-20)

Automated screenshots only (xvfb, Compatibility renderer via `--rendering-driver opengl3`, because this
container has no Vulkan). No human has played this yet.

- platform_start.png: the platform site at the start, hovering a rail hound (its next action shown).
- platform_contact.png: after five waits and a Hold, the hounds are beside the hero; the red tile is
  their shown bite; the log shows Hold taking a bite down to 0.
- bell_garden_lure.png: a Wildcaller throws a noisemaker; the warden heads for it; Mark is refused in
  plain words because a wall blocks sight.

Not visible in these captures: depth of field, SSAO and part of the glow are Forward+ features and the
captures use the Compatibility renderer. On a normal Windows PC Godot runs Forward+ and should show them;
that is untested here.

Commands: `xvfb-run -a -s "-screen 0 1280x720x24" $GODOT --path . --rendering-driver opengl3
--resolution 1280x720 res://scenes/iso_fight.tscn -- --shot=<png> --actions="<dev actions>"`
