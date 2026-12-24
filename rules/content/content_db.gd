class_name ContentDB
extends RefCounted
## Loads and validates authored content. Validation errors are returned, not thrown,
## so tests can assert on them.

const CREATION_DIR := "res://content/creation"
const CLASSES_DIR := "res://content/classes"
const BLUEPRINTS_DIR := "res://content/blueprints"
const CONVERSATIONS_DIR := "res://content/conversations"
const QUESTS_DIR := "res://content/quests"
const RECIPES_DIR := "res://content/recipes"
const PATH_DIR := "res://content/path"
const BUILDINGS_DIR := "res://content/buildings"
const HISTORY_FILE := "res://content/history/history.tres"
const HISTORY_TEXTS_DIR := "res://content/history/texts"
const SKILLS: PackedStringArray = ["melee", "throwing", "first_aid", "mechanics"]

var options: Dictionary = {}  # id -> CreationOption
var classes: Dictionary = {}  # id -> ClassDef
var blueprints := Blueprints.new()
var conversations: Dictionary = {}  # id -> ConversationDef
var quests: Dictionary = {}  # id -> QuestDef
var recipes: Dictionary = {}  # id -> RecipeDef
var path_rules: Dictionary = {}  # id -> PathRuleDef (deeds that fill the hero's path)
var buildings: Dictionary = {}  # id -> BuildingDef
var history: HistoryDef  # what generated histories are built from
var history_texts: Dictionary = {}  # text key -> HistoryTextDef
var errors: PackedStringArray = []


static func load_default() -> ContentDB:
	var db := ContentDB.new()
	db.load_options(CREATION_DIR)
	db.load_classes(CLASSES_DIR)
	db.blueprints.load_dir(BLUEPRINTS_DIR)
	for def: Resource in _load_resources(QUESTS_DIR):
		if def is QuestDef:
			db.add_quest(def)
	for def: Resource in _load_resources(RECIPES_DIR):
		if def is RecipeDef:
			db.add_recipe(def)
	for def: Resource in _load_resources(BUILDINGS_DIR):
		if def is BuildingDef:
			db.add_building(def)
	for def: Resource in _load_resources(CONVERSATIONS_DIR):
		if def is ConversationDef:
			db.add_conversation(def)
			db.errors.append_array(db.validate_conversation(def))
	db.history = load(HISTORY_FILE) as HistoryDef
	for def: Resource in _load_resources(HISTORY_TEXTS_DIR):
		if def is HistoryTextDef:
			db.add_history_text(def)
	db.errors.append_array(db.validate_history())
	for def: Resource in _load_resources(PATH_DIR):
		if def is PathRuleDef:
			if db.path_rules.has(def.id):
				db.errors.append("duplicate path rule: %s" % def.id)
			else:
				db.path_rules[def.id] = def
	db.errors.append_array(db.validate_path_rules())
	return db


## Every path rule reads a deed, writes a kind, says something, and keys on at least one field.
func validate_path_rules() -> PackedStringArray:
	var out := PackedStringArray()
	for rid: String in path_rules:
		var r: PathRuleDef = path_rules[rid]
		if r.id == "" or r.deed == "" or r.kind == "" or r.text == "" or r.key_fields.is_empty():
			out.append("path rule %s needs an id, deed, kind, text and key fields" % rid)
		for field: String in r.where:
			if not (r.where[field] is Array) or (r.where[field] as Array).is_empty():
				out.append("path rule %s: where.%s needs a list of patterns" % [rid, field])
	return out


static func _load_resources(dir_path: String) -> Array:
	var out: Array = []
	var files := DirAccess.get_files_at(dir_path)
	files.sort()
	for file_name in files:
		var clean := file_name.trim_suffix(".remap")
		if clean.ends_with(".tres"):
			out.append(load("%s/%s" % [dir_path, clean]))
	return out


func add_history_text(def: HistoryTextDef) -> void:
	if history_texts.has(def.key):
		errors.append("duplicate history text: %s" % def.key)
		return
	history_texts[def.key] = def
	errors.append_array(HistoryWriter.validate(def))


## Checks the history content: every list the generator draws from has something in it, every
## event kind has its text, and every artifact kind maps to a real blueprint and mods.
func validate_history() -> PackedStringArray:
	var out := PackedStringArray()
	if history == null:
		return PackedStringArray(["no history content"])
	for list_name in ["consonants", "vowels", "sibilants", "liquids", "finals", "shapes", "terrains"]:
		if (history.get(list_name) as PackedStringArray).is_empty():
			out.append("history: %s is empty" % list_name)
	if history.spellings.is_empty():
		out.append("history: spellings is empty")
	for pool in ["adjective", "nature", "virtue", "folk", "hardship"]:
		if (history.meanings.get(pool, []) as Array).is_empty():
			out.append("history: meanings %s is empty" % pool)
	for terrain in history.terrains:
		if not history.terrain_words.has(terrain):
			out.append("history: no terrain words for %s" % terrain)
		var any := false
		for kind: String in history.site_kinds:
			any = any or (history.site_kinds[kind]["terrains"] as Array).has(terrain)
		if not any:
			out.append("history: no site kind for terrain %s" % terrain)
	for kind: String in history.artifacts:
		var a: Dictionary = history.artifacts[kind]
		if not blueprints.defs.has(str(a.get("blueprint", ""))):
			out.append("history: artifact %s has no blueprint %s" % [kind, a.get("blueprint", "")])
		for mod: String in a.get("mods", []):
			if not recipes.has(mod):
				out.append("history: artifact %s has no mod %s" % [kind, mod])
		for terrain in history.terrains:
			if (a.get("materials", {}).get(terrain, []) as Array).is_empty():
				out.append("history: artifact %s has no material for %s" % [kind, terrain])
	for t: String in history.temperaments:
		if (history.temperaments[t].get("weights", {}) as Dictionary).is_empty() or (history.temperaments[t].get("roles", {}) as Dictionary).is_empty() or not history.temperaments[t].has("usurp"):
			out.append("history: temperament %s needs weights, roles and usurp" % t)
	for key: String in HistoryWriter.SLOTS:
		if not history_texts.has(key):
			out.append("history: no text for %s" % key)
	return out


func add_quest(def: QuestDef) -> void:
	if quests.has(def.id):
		errors.append("duplicate quest id: %s" % def.id)
		return
	quests[def.id] = def


## Adds a recipe, checking that what it makes and needs exist.
func add_recipe(def: RecipeDef) -> void:
	if recipes.has(def.id):
		errors.append("duplicate recipe id: %s" % def.id)
		return
	if def.kind == "item" and not blueprints.defs.has(def.makes):
		errors.append("recipe %s: no blueprint %s" % [def.id, def.makes])
	for bp_id: String in def.needs:
		if not blueprints.defs.has(bp_id):
			errors.append("recipe %s: no blueprint %s" % [def.id, bp_id])
	recipes[def.id] = def


## Adds a building kind, checking its blueprint, its materials and its placement word.
func add_building(def: BuildingDef) -> void:
	if buildings.has(def.id):
		errors.append("duplicate building id: %s" % def.id)
		return
	if not blueprints.defs.has(def.blueprint):
		errors.append("building %s: no blueprint %s" % [def.id, def.blueprint])
	for bp_id: String in def.cost:
		if not blueprints.defs.has(bp_id):
			errors.append("building %s: no blueprint %s" % [def.id, bp_id])
	if not ["anywhere", "in_glow", "not_in_glow"].has(def.placement):
		errors.append("building %s: unknown placement %s" % [def.id, def.placement])
	var rows := "".join(def.footprint)
	if def.footprint.is_empty() or rows.count(def.core) != 1:
		errors.append("building %s: its footprint needs exactly one core %s" % [def.id, def.core])
	for row in def.footprint:
		if row.length() != def.footprint[0].length():
			errors.append("building %s: footprint rows differ in length" % def.id)
	for ch in rows:
		if ch != "#" and ch != "+" and ch != "." and ch != def.core and not def.pieces.has(ch):
			errors.append("building %s: footprint has unknown %s" % [def.id, ch])
	for ch: String in def.pieces:
		if not blueprints.defs.has(str(def.pieces[ch])):
			errors.append("building %s: no piece blueprint %s" % [def.id, def.pieces[ch]])
	for bp_id: String in def.job.get("uses", {}):
		if not blueprints.defs.has(bp_id):
			errors.append("building %s: its job uses no blueprint %s" % [def.id, bp_id])
	var makes := str(def.job.get("makes", ""))
	if makes != "" and not blueprints.defs.has(makes):
		errors.append("building %s: its job makes no blueprint %s" % [def.id, makes])
	buildings[def.id] = def


func add_conversation(def: ConversationDef) -> void:
	if conversations.has(def.id):
		errors.append("duplicate conversation id: %s" % def.id)
		return
	conversations[def.id] = def


## Problems with a conversation: unknown nodes, conditions, actions, quests or items.
func validate_conversation(def: ConversationDef) -> PackedStringArray:
	var out := PackedStringArray()
	if not def.nodes.has("start"):
		out.append("%s: no start node" % def.id)
	for node_id: String in def.nodes:
		var node: Dictionary = def.nodes[node_id]
		var checks: Array = []
		for v: Dictionary in node.get("variants", []):
			checks.append_array(v.get("if", []))
		for c: Dictionary in node.get("choices", []):
			var goto := str(c.get("goto", "start"))
			if goto != "end" and not def.nodes.has(goto):
				out.append("%s/%s/%s: no node %s" % [def.id, node_id, c.get("id", "?"), goto])
			checks.append_array(c.get("if", []))
			for action: Dictionary in c.get("do", []):
				out.append_array(_check_term(def.id, node_id, action, Talk.ACTIONS))
		for cond: Dictionary in checks:
			out.append_array(_check_term(def.id, node_id, cond, Talk.CONDITIONS))
	return out


func _check_term(conv: String, node_id: String, term: Dictionary, known: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in term:
		if not known.has(key):
			out.append("%s/%s: unknown %s" % [conv, node_id, key])
			continue
		var value: Variant = term[key]
		if key.contains("quest"):
			var quest_id := str(value[0]) if value is Array else str(value)
			if not quests.has(quest_id):
				out.append("%s/%s: unknown quest %s" % [conv, node_id, quest_id])
		if key in ["give_item", "take_item", "has_item"] and not blueprints.defs.has(str(value)):
			out.append("%s/%s: unknown item %s" % [conv, node_id, value])
	return out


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
		if options.has(opt.id) or classes.has(opt.id):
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
