class_name GameEvent
extends RefCounted
## A message fired at an entity. Any part may veto it, which stops later parts (Qud's model).

## Names kept for Q6's materials and interactions; nothing fires them yet.
const RESERVED: Array[StringName] = [&"heat_applied", &"entered_cell", &"coated", &"discharged"]

var id: StringName
var data: Dictionary
var vetoed := false
var reason := ""


func _init(event_id: StringName = &"", payload: Dictionary = {}) -> void:
	id = event_id
	data = payload


func veto(why: String) -> void:
	vetoed = true
	reason = why
