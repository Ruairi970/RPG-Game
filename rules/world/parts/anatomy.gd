class_name Anatomy
extends Part
## The body: parts, wounds and what moves it. Built from a shape and sizes.

var shape := "humanoid"
var sizes: Dictionary = {"torso": 8, "limb": 4, "head": 4}
var body: Body
var regen := 0  # hundredths of a point of natural regeneration built up (see Healing)
var hurt_turn := -1000000  # the last turn this body took damage
var mend := 0  # hundredths built up toward bringing back the first crippled part (see Healing)


func setup() -> void:
	body = Body.from_shape(shape, sizes)


func wants(event_id: StringName) -> bool:
	return event_id == &"before_action"


func handle(ev: GameEvent) -> void:
	if str((ev.data as Dictionary).get("action", {}).get("type", "")) == "step" and not body.can_walk():
		ev.veto("cannot_walk")


func to_dict() -> Dictionary:
	return {"type": type, "shape": shape, "sizes": sizes.duplicate(), "body": body.to_dict(), "regen": regen, "hurt_turn": hurt_turn, "mend": mend}


func load_dict(d: Dictionary) -> void:
	shape = str(d.get("shape", "humanoid"))
	sizes = JsonUtil.decode(d.get("sizes", {}))
	body = Body.from_dict(JsonUtil.decode(d.get("body", {})))
	regen = int(d.get("regen", 0))
	hurt_turn = int(d.get("hurt_turn", -1000000))
	mend = int(d.get("mend", 0))
