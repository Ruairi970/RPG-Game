class_name GameEvent
extends RefCounted
## A message fired at an entity. Any part may veto it, which stops later parts (Qud's model).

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
