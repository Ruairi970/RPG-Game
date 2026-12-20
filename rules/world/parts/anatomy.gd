class_name Anatomy
extends Part
## The body: parts, wounds and what moves it. Built from a shape and sizes.

var shape := "humanoid"
var sizes: Dictionary = {"torso": 8, "limb": 4, "head": 4}
var body: Body


func setup() -> void:
	body = Body.from_shape(shape, sizes)


func wants(event_id: StringName) -> bool:
	return event_id == &"before_action"


func handle(ev: GameEvent) -> void:
	if str((ev.data as Dictionary).get("action", {}).get("type", "")) == "step" and not body.can_walk():
		ev.veto("cannot_walk")


func to_dict() -> Dictionary:
	return {"type": type, "shape": shape, "sizes": sizes.duplicate(), "body": body.to_dict()}


func load_dict(d: Dictionary) -> void:
	shape = str(d.get("shape", "humanoid"))
	sizes = JsonUtil.decode(d.get("sizes", {}))
	body = Body.from_dict(JsonUtil.decode(d.get("body", {})))
