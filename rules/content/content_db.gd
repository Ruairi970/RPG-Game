class_name ContentDB
extends RefCounted
## Loads and validates authored content. Validation errors are returned, not thrown,
## so tests can assert on them.

const EVOLUTIONS_DIR := "res://content/evolutions"
const CREATION_DIR := "res://content/creation"
const SKILLS: PackedStringArray = ["melee", "throwing", "first_aid", "mechanics"]

var evolutions: Dictionary = {}  # id -> EvolutionDef
var options: Dictionary = {}  # id -> CreationOption
var errors: PackedStringArray = []


static func load_default() -> ContentDB:
	var db := ContentDB.new()
	db.load_evolutions(EVOLUTIONS_DIR)
	db.load_options(CREATION_DIR)
	return db


func load_options(dir_path: String) -> void:
	var files := DirAccess.get_files_at(dir_path)
	files.sort()
	for file_name in files:
		var clean := file_name.trim_suffix(".remap")
		if not clean.ends_with(".tres"):
			continue
		var opt := load("%s/%s" % [dir_path, clean]) as CreationOption
		if opt == null or opt.id == "":
			errors.append("%s: not a CreationOption" % clean)
			continue
		if options.has(opt.id) or evolutions.has(opt.id):
			errors.append("duplicate id: %s" % opt.id)
			continue
		options[opt.id] = opt
	_validate_options()


func _validate_options() -> void:
	for opt_id: String in options:
		var opt: CreationOption = options[opt_id]
		if not CreationOption.KINDS.has(opt.kind):
			errors.append("%s: unknown kind %s" % [opt_id, opt.kind])
		if opt.description == "":
			errors.append("%s: missing description" % opt_id)
		if opt.kind == CreationOption.KIND_BLOODLINE:
			if opt.awakenings.size() != 2 or opt.price == "":
				errors.append("%s: a bloodline needs a price and two awakenings" % opt_id)
		for entry in opt.skills:
			if not SKILLS.has(entry.split(":")[0]):
				errors.append("%s: unknown skill %s" % [opt_id, entry])


## Options of one kind, sorted by id.
func options_of(kind: String) -> PackedStringArray:
	var ids := PackedStringArray()
	for opt_id: String in options:
		if (options[opt_id] as CreationOption).kind == kind:
			ids.append(opt_id)
	ids.sort()
	return ids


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
