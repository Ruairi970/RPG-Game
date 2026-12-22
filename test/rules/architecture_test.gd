extends GdUnitTestSuite
## The architecture rules in CLAUDE.md that a test can check, read from the source files.

const RULES := "res://rules"
const GAME := "res://game"
const RNG_FILE := "res://rules/core/rng_streams.gd"
## Places are still set up in code here (docs/ARCHITECTURE.md, Known debt). Add nothing to this list.
const NAMES_ALLOWED: PackedStringArray = ["res://rules/world/zones.gd"]


func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append("%s/%s" % [dir, file])
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_scripts("%s/%s" % [dir, sub]))
	return out


## "file:line: text" for each line of `paths` that matches.
func _matches(paths: PackedStringArray, pattern: String) -> PackedStringArray:
	var regex := RegEx.create_from_string(pattern)
	assert_bool(regex.is_valid()).is_true()
	var out := PackedStringArray()
	for path in paths:
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for n in lines.size():
			if regex.search(lines[n]) != null:
				out.append("%s:%d: %s" % [path, n + 1, lines[n].strip_edges()])
	return out


## Ids of creatures (blueprints with a Brain), conversations and quests.
func _named_ids() -> PackedStringArray:
	var db := ContentDB.load_default()
	var out := PackedStringArray()
	for id: String in db.blueprints.defs:
		if (db.blueprints.resolved(id).get("parts", {}) as Dictionary).has("Brain"):
			out.append(id)
	for id: String in db.conversations:
		out.append(id)
	for id: String in db.quests:
		out.append(id)
	return out


func test_the_scan_finds_the_scripts() -> void:
	assert_array(_scripts(RULES)).contains([RNG_FILE, "res://rules/world/parts/brain.gd"])
	assert_array(_scripts(GAME)).is_not_empty()
	assert_array(_named_ids()).contains(["seal_bull", "cathal"])


func test_no_unfinished_markers() -> void:
	var paths := _scripts(RULES)
	paths.append_array(_scripts(GAME))
	assert_array(_matches(paths, "\\b(TODO|FIXME|XXX|HACK)\\b")).is_empty()


func test_rules_have_no_nodes_signals_or_presentation() -> void:
	assert_array(_matches(_scripts(RULES), "^extends (Node|Control|Sprite|Camera|Canvas)|^signal |res://(game|scenes)/")).is_empty()


func test_rules_draw_random_numbers_only_from_the_streams() -> void:
	var paths := _scripts(RULES)
	paths.remove_at(paths.find(RNG_FILE))
	assert_array(_matches(paths, "\\b(randi|randf|randfn|randi_range|randf_range|randomize|pick_random|shuffle)\\(|RandomNumberGenerator\\.new")).is_empty()


func test_rules_never_single_out_a_creature_person_or_quest() -> void:
	var paths := PackedStringArray()
	for path in _scripts(RULES):
		if not NAMES_ALLOWED.has(path):
			paths.append(path)
	assert_array(_matches(paths, "\"(%s)\"" % "|".join(_named_ids()))).is_empty()
