class_name Settlement
extends RefCounted
## The tram depot. A few plots, one live power feed, salvage to spend.
## Structures can be moved freely once built; only the powered plot's structure
## sends its effect into the field.

const PLOT_COUNT := 4
const POWERED_PLOT := 0
const STARTING_SALVAGE := 4
## The depot provisioner, Darkest Dungeon style: buy before you leave, in salvage.
## Provisions you bring home unused are lost (they are spent on the depot's survivors).
const PRICES := {"torch": 1, "bandage": 1, "noisemaker": 1, "crowbar": 2, "tonic": 2}

var salvage := STARTING_SALVAGE
var plots: Dictionary = {}  # plot index -> structure id
var resolved_expeditions: PackedStringArray = []
var expeditions_started := 0
var memorial: Array = []  # survivors lost, newest last

var _defs: Dictionary = {}  # id -> StructureDef


static func load_defs(dir_path: String = "res://content/structures") -> Dictionary:
	var defs := {}
	var files := DirAccess.get_files_at(dir_path)
	files.sort()
	for file_name in files:
		var clean := file_name.trim_suffix(".remap")
		if clean.ends_with(".tres"):
			var def := load("%s/%s" % [dir_path, clean]) as StructureDef
			if def != null and def.id != "":
				defs[def.id] = def
	return defs


func _init(defs: Dictionary = {}) -> void:
	_defs = defs if not defs.is_empty() else Settlement.load_defs()


func def(structure_id: String) -> StructureDef:
	return _defs.get(structure_id)


func structure_ids() -> PackedStringArray:
	var ids := PackedStringArray(_defs.keys())
	ids.sort()
	return ids


func can_build(structure_id: String, plot: int) -> String:
	if not _defs.has(structure_id):
		return "unknown_structure"
	if plot < 0 or plot >= PLOT_COUNT:
		return "no_such_plot"
	if plots.has(plot):
		return "plot_taken"
	if plots.values().has(structure_id):
		return "already_built"
	if salvage < (_defs[structure_id] as StructureDef).cost:
		return "not_enough_salvage"
	return ""


func build(structure_id: String, plot: int) -> String:
	var problem := can_build(structure_id, plot)
	if problem != "":
		return problem
	salvage -= (_defs[structure_id] as StructureDef).cost
	plots[plot] = structure_id
	return ""


## Moving is free, so the player can rewire which project is powered.
func move(from_plot: int, to_plot: int) -> String:
	if not plots.has(from_plot):
		return "nothing_there"
	if to_plot < 0 or to_plot >= PLOT_COUNT:
		return "no_such_plot"
	if plots.has(to_plot):
		var other: String = plots[to_plot]
		plots[to_plot] = plots[from_plot]
		plots[from_plot] = other
	else:
		plots[to_plot] = plots[from_plot]
		plots.erase(from_plot)
	return ""


## Tear a structure down for most of its materials back. Never returns more than it cost.
func reclaim(plot: int) -> String:
	if not plots.has(plot):
		return "nothing_there"
	var def_: StructureDef = _defs[plots[plot]]
	salvage += maxi(0, def_.cost - 1)
	plots.erase(plot)
	return ""


## The field effects the next expedition will carry.
func powered_effects() -> PackedStringArray:
	var out := PackedStringArray()
	if plots.has(POWERED_PLOT):
		var def_: StructureDef = _defs.get(plots[POWERED_PLOT])
		if def_ != null and def_.field_effect != "":
			out.append(def_.field_effect)
	return out


## What placing a structure on a plot would do, before committing.
func preview(structure_id: String, plot: int) -> String:
	var def_: StructureDef = _defs.get(structure_id)
	if def_ == null:
		return ""
	if plot == POWERED_PLOT:
		return "%s on the powered plot: %s" % [def_.display_name, def_.description]
	return "%s on an unpowered plot: built, but no effect in the field until it is moved onto power." % def_.display_name


## Banks an expedition's carried salvage exactly once, even after a reload.
func resolve_return(expedition_id: String, carried_salvage: int) -> bool:
	if resolved_expeditions.has(expedition_id):
		return false
	resolved_expeditions.append(expedition_id)
	salvage += carried_salvage
	return true


func to_dict() -> Dictionary:
	var plot_data := {}
	for plot: int in plots:
		plot_data[str(plot)] = plots[plot]
	return {
		"salvage": salvage, "plots": plot_data, "resolved_expeditions": Array(resolved_expeditions),
		"expeditions_started": expeditions_started, "memorial": memorial.duplicate(true),
	}


static func from_dict(data: Dictionary, defs: Dictionary = {}) -> Settlement:
	var s := Settlement.new(defs)
	s.salvage = int(data.get("salvage", 0))
	for key: String in data.get("plots", {}):
		s.plots[int(key)] = str(data["plots"][key])
	s.resolved_expeditions = PackedStringArray(data.get("resolved_expeditions", []))
	s.expeditions_started = int(data.get("expeditions_started", 0))
	s.memorial = (data.get("memorial", []) as Array).duplicate(true)
	return s
