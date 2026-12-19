class_name Prop
extends RefCounted
## A thing on the line that can be used, struck or broken: a bell, a cable, a grate.

var id: String
var kind: String
var slot: int = 0
var depth: int = CombatLine.BACK
var state: Dictionary = {}


func _init(prop_id: String = "", prop_kind: String = "", at_slot: int = 0, at_depth: int = CombatLine.BACK) -> void:
	id = prop_id
	kind = prop_kind
	slot = at_slot
	depth = at_depth
