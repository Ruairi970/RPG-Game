class_name StormGlass
extends Part
## A System relic that holds one bolt of lightning (see Lightning). Spent, it charges again at
## the next dawn (06:00).

var charges := 1
var max_charges := 1
var range := 6
var last_dawn := -1  # the dawn it last charged at or was used after (see dawn_index)


## How many dawns have passed by this turn: day 0 before 06:00 is -1.
static func dawn_index(turn: int) -> int:
	return floori(float(turn - Light.DAWN) / float(Zone.TURNS_PER_DAY))


func wants(event_id: StringName) -> bool:
	return event_id == &"turn_tick"


func handle(ev: GameEvent) -> void:
	if ev.id != &"turn_tick":
		return
	var dawn := dawn_index(int(ev.data.get("turn", 0)))
	if dawn > last_dawn:
		last_dawn = dawn
		charges = max_charges
