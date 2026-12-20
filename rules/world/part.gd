class_name Part
extends RefCounted
## One component of an entity. Subclasses set `type` in _init, answer the events they
## want, and save their own fields. Blueprint params fill matching fields.

var type := ""
var entity: Entity


func wants(_event_id: StringName) -> bool:
	return false


## Call ev.veto(reason) to stop the event.
func handle(_ev: GameEvent) -> void:
	pass


func to_dict() -> Dictionary:
	return {"type": type}


func load_dict(_d: Dictionary) -> void:
	pass


## Sets each field named in params, converting JSON floats back to the field's type.
func apply_params(params: Dictionary) -> void:
	for key: String in params:
		if not (key in self):
			continue
		var current: Variant = get(key)
		var value: Variant = params[key]
		match typeof(current):
			TYPE_INT:
				set(key, int(value))
			TYPE_BOOL:
				set(key, bool(value))
			TYPE_STRING:
				set(key, str(value))
			TYPE_VECTOR2I:
				set(key, Vector2i(int(value[0]), int(value[1])) if value is Array else value)
			TYPE_PACKED_STRING_ARRAY:
				set(key, PackedStringArray(value))
			TYPE_DICTIONARY:
				set(key, (value as Dictionary).duplicate(true))
			_:
				set(key, value)
