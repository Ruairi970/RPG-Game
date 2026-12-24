class_name LightSource
extends Part
## Something that gives light when lit (Caves of Qud's light sources): a torch lights `radius`
## tiles around whoever carries it, or around the tile it lies on. Lit, it burns down one turn at
## a time and goes out for good at zero.

const BURN_TURNS := 300

var radius := 4
var lit := false
var turns_left := BURN_TURNS


func wants(event_id: StringName) -> bool:
	return event_id == &"turn_tick"


func handle(ev: GameEvent) -> void:
	if ev.id == &"turn_tick" and lit:
		turns_left = maxi(0, turns_left - int(ev.data.get("turns", 1)))
		if turns_left == 0:
			lit = false
