class_name ContentDB
extends RefCounted
## Loads and validates authored content. Validation errors are returned, not thrown,
## so tests can assert on them.

const EVOLUTIONS_DIR := "res://content/evolutions"

var evolutions: Dictionary = {}  # id -> EvolutionDef
var errors: PackedStringArray = []


static func load_default() -> ContentDB:
	var db := ContentDB.new()
	db.load_evolutions(EVOLUTIONS_DIR)
	return db


func load_evolutions(dir_path: String) -> void:
	var files := DirAccess.get_files_at(dir_path)
	files.sort()
	for file_name in files:
		var clean := file_name.trim_suffix(".remap")
		if not clean.ends_with(".tres"):
			continue
		var def := load("%s/%s" % [dir_path, clean]) as EvolutionDef
		if def == null:
			errors.append("%s: not an EvolutionDef" % clean)
			continue
		add_evolution(def)
	validate()


func add_evolution(def: EvolutionDef) -> void:
	if def.id == "":
		errors.append("evolution with empty id")
		return
	if evolutions.has(def.id):
		errors.append("duplicate evolution id: %s" % def.id)
		return
	evolutions[def.id] = def


func validate() -> void:
	for evo_id: String in evolutions:
		var def: EvolutionDef = evolutions[evo_id]
		if def.tier != EvolutionDef.TIER_UNIVERSAL and def.requires_all.is_empty():
			errors.append("%s: earned evolution needs requires_all" % evo_id)
		if def.tier == EvolutionDef.TIER_HYBRID and def.requires_all.size() < 2:
			errors.append("%s: hybrid needs two or more requirements" % evo_id)
		for other in def.excludes:
			if not evolutions.has(other):
				errors.append("%s: excludes unknown id %s" % [evo_id, other])
		if def.explanation == "":
			errors.append("%s: missing explanation" % evo_id)


func sorted_ids() -> PackedStringArray:
	var ids := PackedStringArray(evolutions.keys())
	ids.sort()
	return ids
