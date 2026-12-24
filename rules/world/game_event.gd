class_name GameEvent
extends RefCounted
## A message fired at an entity. Any part may veto it, which stops later parts (Qud's model).

## Events Q5 reserved, fired since Q6: heat_applied {zone, amount, by} (Fire.heat; may change
## the amount or veto), entered_cell {zone, at} (a step), coated {zone, liquid} (a pool),
## discharged {zone, by, damage} (a bolt, before it hurts; may veto).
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
