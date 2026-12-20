class_name ContentDB
extends RefCounted
## Loads and validates authored content. Validation errors are returned, not thrown,
## so tests can assert on them.

const EVOLUTIONS_DIR := "res://content/evolutions"
const CREATION_DIR := "res://content/creation"
const CLASSES_DIR := "res://content/classes"
const SKILLS: PackedStringArray = ["melee", "throwing", "first_aid", "mechanics"]

var evolutions: Dictionary = {}  # id -> EvolutionDef
var options: Dictionary = {}  # id -> CreationOption
var classes: Dictionary = {}  # id -> ClassDef
var errors: PackedStringArray = []


static func load_default() -> ContentDB:
	var db := ContentDB.new()
	db.load_evolutions(EVOLUTIONS_DIR)
	db.load_options(CREATION_DIR)
	db.load_classes(CLASSES_DIR)
	return db


func load_classes(dir_path: String) -> void:
	var files := DirAccess.get_files_at(dir_path)
	files.sort()
	for file_name in files:
		var clean := file_name.trim_suffix(".remap")
		if not clean.ends_with(".tres"):
			continue
		var def := load("%s/%s" % [dir_path, clean]) as ClassDef
		if def == null or def.id == "":
			errors.append("%s: not a ClassDef" % clean)
			continue
		if classes.has(def.id) or options.has(def.id):
			errors.append("duplicate id: %s" % def.id)
			continue
		classes[def.id] = def
	var baselines := {}
	for class_id: String in classes:
		var def: ClassDef = classes[class_id]
		var arch: CreationOption = options.get(def.archetype)
		if arch == null or arch.kind != CreationOption.KIND_ARCHETYPE:
			errors.append("%s: unknown archetype %s" % [class_id, def.archetype])
		var sum := 0
		for g in def.growth:
			sum += g
		if def.growth.size() != 5 or sum != 5:
			errors.append("%s: growth must be 5 numbers summing to 5" % class_id)
		if def.actions.is_empty() or def.hint == "" or def.trade_off == "":
			errors.append("%s: needs an action, a hint and a trade-off" % class_id)
		if def.baseline:
			baselines[def.archetype] = int(baselines.get(def.archetype, 0)) + 1
		elif def.requirements.is_empty():
			errors.append("%s: an earned class needs requirements" % class_id)
		for req in def.requirements:
			if req.split("|").size() != 5 or not req.split("|")[1].is_valid_int():
				errors.append("%s: bad requirement %s" % [class_id, req])
	for arch_id in options_of(CreationOption.KIND_ARCHETYPE):
		if int(baselines.get(arch_id, 0)) != 1:
			errors.append("%s: needs exactly one baseline class" % arch_id)


## Classes of one archetype, baseline first, then by id.
func classes_of(archetype: String) -> PackedStringArray:
	var ids := PackedStringArray()
	for class_id: String in classes:
		if (classes[class_id] as ClassDef).archetype == archetype:
			ids.append(class_id)
	ids.sort()
	var out := PackedStringArray()
	for class_id in ids:
		if (classes[class_id] as ClassDef).baseline:
			out.append(class_id)
	for class_id in ids:
		if not out.has(class_id):
			out.append(class_id)
	return out


## Archetypes an origin's Aspects open, sorted by id.
func archetypes_for(origin: String) -> PackedStringArray:
	var out := PackedStringArray()
	var opt: CreationOption = options.get(origin)
	if opt == null:
		return out
	for arch_id in options_of(CreationOption.KIND_ARCHETYPE):
		var ok := true
		for aspect in (options[arch_id] as CreationOption).aspects:
			if not opt.aspects.has(aspect):
				ok = false
		if ok:
			out.append(arch_id)
	return out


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
		for aspect in opt.aspects:
			if not CreationOption.ASPECTS.has(aspect):
				errors.append("%s: unknown aspect %s" % [opt_id, aspect])
		if opt.kind == CreationOption.KIND_ORIGIN and opt.aspects.size() != 3:
			errors.append("%s: an origin needs three aspects" % opt_id)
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
