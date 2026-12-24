class_name Temperature
extends Part
## How hot a thing is (Caves of Qud's temperature): 25 at rest. At or above its flame point it
## burns (flesh 400, cloth and wood 300; -1 never burns, as stone). `by` is whose fire heated it
## last, so a burn is that creature's doing. Coated in water, it goes out at once.

var temperature := 25
var flame_point := 400
var by := ""


func wants(event_id: StringName) -> bool:
	return event_id == &"coated"


func handle(ev: GameEvent) -> void:
	if ev.id == &"coated" and bool(Liquids.KINDS.get(str(ev.data.get("liquid", "")), {}).get("puts_out", false)):
		temperature = mini(temperature, Fire.REST)
		by = ""
