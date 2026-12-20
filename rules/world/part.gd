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


## Saves every script variable except type and entity. Override for objects such as Body.
func to_dict() -> Dictionary:
	var out := {"type": type}
	for name in _field_names():
		out[name] = JsonUtil.encode(get(name))
	return out


func load_dict(d: Dictionary) -> void:
	var values := {}
	for key: String in d:
		if key != "type":
			values[key] = JsonUtil.decode(d[key])
	apply_params(values)


func _field_names() -> PackedStringArray:
	var out := PackedStringArray()
	for prop: Dictionary in get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var name := str(prop["name"])
		if name != "type" and name != "entity" and not name.begins_with("_"):
			out.append(name)
	return out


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
				set(key, JsonUtil.decode((value as Dictionary).duplicate(true)))
			_:
				set(key, value)
