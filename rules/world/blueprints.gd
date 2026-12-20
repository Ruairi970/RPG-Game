class_name Blueprints
extends RefCounted
## Loads blueprint Resources, resolves inheritance once, validates, and spawns entities.

var defs: Dictionary = {}  # id -> BlueprintDef
var errors: PackedStringArray = []
var _resolved: Dictionary = {}  # id -> resolved dictionary ({} when invalid)


func load_dir(path: String) -> void:
	var files := DirAccess.get_files_at(path)
	files.sort()
	for file_name in files:
		var clean := file_name.trim_suffix(".remap")
		if not clean.ends_with(".tres"):
			continue
		var def := load("%s/%s" % [path, clean]) as BlueprintDef
		if def == null or def.id == "":
			errors.append("%s: not a BlueprintDef" % clean)
			continue
		add(def)
	validate()


func add(def: BlueprintDef) -> void:
	if defs.has(def.id):
		errors.append("duplicate blueprint id: %s" % def.id)
		return
	defs[def.id] = def


func validate() -> void:
	_resolved.clear()
	var ids := PackedStringArray(defs.keys())
	ids.sort()
	for bp_id in ids:
		var problem := _resolve(bp_id, {})
		if problem != "":
			errors.append("%s: %s" % [bp_id, problem])
			_resolved[bp_id] = {}


## {"parts": {type: params}, "tags": [...], "display_name": String}, or {} if invalid.
func resolved(bp_id: String) -> Dictionary:
	return _resolved.get(bp_id, {})


func spawn(bp_id: String, entity_id: String) -> Entity:
	var r := resolved(bp_id)
	if r.is_empty():
		errors.append("cannot spawn unknown or invalid blueprint %s" % bp_id)
		return null
	if (defs[bp_id] as BlueprintDef).abstract:
		errors.append("cannot spawn abstract blueprint %s" % bp_id)
		return null
	var e := Entity.new(entity_id, bp_id)
	for type_name: String in r["parts"]:
		var p := PartRegistry.create(type_name)
		p.apply_params(r["parts"][type_name])
		e.add_part(p)
		if p.has_method("setup"):
			p.call("setup")
	return e


func _resolve(bp_id: String, visiting: Dictionary) -> String:
	if _resolved.has(bp_id):
		return "" if not (_resolved[bp_id] as Dictionary).is_empty() else "invalid parent"
	if visiting.has(bp_id):
		return "inheritance cycle"
	if not defs.has(bp_id):
		return "unknown blueprint"
	visiting[bp_id] = true
	var def: BlueprintDef = defs[bp_id]
	var out := {"parts": {}, "tags": [], "display_name": def.display_name}
	if def.inherits != "":
		if not defs.has(def.inherits):
			return "inherits missing blueprint %s" % def.inherits
		var problem := _resolve(def.inherits, visiting)
		if problem != "":
			return problem if problem == "inheritance cycle" else "invalid parent %s" % def.inherits
		var parent: Dictionary = _resolved[def.inherits]
		out["parts"] = (parent["parts"] as Dictionary).duplicate(true)
		out["tags"] = (parent["tags"] as Array).duplicate()
		if def.display_name == "":
			out["display_name"] = parent["display_name"]
	var known := PartRegistry.types()
	for entry: Dictionary in def.parts:
		var type_name := str(entry.get("type", ""))
		if not known.has(type_name):
			return "unknown part type %s" % type_name
		var params: Dictionary = (out["parts"] as Dictionary).get(type_name, {}).duplicate(true)
		params.merge(entry.get("params", {}), true)
		out["parts"][type_name] = params
	for tag in def.tags:
		if not (out["tags"] as Array).has(tag):
			(out["tags"] as Array).append(tag)
	_resolved[bp_id] = out
	return ""
