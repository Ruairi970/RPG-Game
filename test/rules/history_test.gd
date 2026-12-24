extends GdUnitTestSuite
## Generated histories (docs/plans/histories.md, tasks 1 to 4): the history stream, the replacement
## grammar, the content and the generator (Caves of Qud's sultan histories, as keepers of the heart).

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


# Task 1: the seed and the stream

func test_the_history_stream_leaves_the_other_streams_alone() -> void:
	var streams := RngStreams.new(42)
	assert_bool(RngStreams.NAMES.has("history")).is_true()
	var loot := RngStreams.new(42).stream("loot").randi()
	streams.stream("history").randi()
	assert_int(streams.stream("loot").randi()).is_equal(loot)


func test_streams_saved_before_the_history_stream_still_load() -> void:
	var old := {"master_seed": 7, "streams": {"loot": {"seed": "5", "state": "9"}}}
	var streams := RngStreams.from_dict(old)
	assert_int(streams.stream("history").seed).is_equal(RngStreams.new(7).stream("history").seed)


# Task 2: the grammar

func test_a_slot_reads_the_context_and_can_be_capitalised() -> void:
	var rng := RandomNumberGenerator.new()
	var text := HistoryGrammar.expand("#name.cap# ground #thing# at #place#.", {"name": "ultan", "thing": ["axes"], "place": "Brockley"}, rng)
	assert_str(text).is_equal("Ultan ground axes at Brockley.")


func test_a_list_slot_picks_from_the_stream() -> void:
	var picks := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 40:
		picks[HistoryGrammar.expand("#x#", {"x": ["a", "b", "c"]}, rng)] = true
	assert_int(picks.size()).is_equal(3)


func test_slots_lists_every_slot_once() -> void:
	assert_array(Array(HistoryGrammar.slots("#a# and #b.cap#, #a#"))).contains_exactly(["a", "b"])


func test_a_slot_the_context_lacks_is_marked_for_validation() -> void:
	var text := HistoryGrammar.expand("#who# came", {}, RandomNumberGenerator.new())
	assert_str(text).contains(HistoryGrammar.MISSING)


# Task 3: naming languages (Martin O'Leary's method)

func _def() -> HistoryDef:
	return load("res://content/history/history.tres") as HistoryDef


func _lang(seed_value: int) -> NamingLanguage:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return NamingLanguage.make(_def(), rng)


func test_a_meaning_keeps_its_morpheme() -> void:
	var l := _lang(5)
	var ash := l.morpheme("ash")
	l.morpheme("ford")
	assert_str(l.morpheme("ash")).is_equal(ash)
	assert_str(l.word(PackedStringArray(["ash", "ford"]))).is_equal(NamingLanguage.capital(ash + l.morpheme("ford")))


func test_words_avoid_banned_pairs_and_doubled_letters() -> void:
	var l := _lang(11)
	for i in 200:
		var s := l.syllable()
		assert_bool(l.ok(s)).override_failure_message("bad syllable " + s).is_true()


func test_the_same_seed_makes_the_same_language() -> void:
	var a := _lang(9)
	var b := _lang(9)
	assert_str(a.word(PackedStringArray(["grey", "hold"]))).is_equal(b.word(PackedStringArray(["grey", "hold"])))
	assert_str(a.given_name()).is_equal(b.given_name())


func test_two_languages_use_different_sounds() -> void:
	var differ := 0
	for s in 10:
		var a := _lang(100 + s)
		var b := _lang(200 + s)
		if a.consonants != b.consonants or a.shape != b.shape or a.spelling != b.spelling:
			differ += 1
	assert_int(differ).is_greater_equal(9)


# Task 4: the simulated legends

func _history(seed_value: int) -> History:
	return History.generate(db, seed_value)


func _event(h: History, id: String) -> Dictionary:
	for e: Dictionary in h.events:
		if str(e["id"]) == id:
			return e
	return {}


func test_the_content_loads_without_errors() -> void:
	assert_array(Array(db.errors)).is_empty()
	assert_object(db.history).is_not_null()


func test_the_same_seed_writes_the_same_history() -> void:
	assert_str(JSON.stringify(_history(77).to_dict())).is_equal(JSON.stringify(_history(77).to_dict()))


func test_two_seeds_write_different_histories() -> void:
	assert_str(JSON.stringify(_history(77).to_dict())).is_not_equal(JSON.stringify(_history(78).to_dict()))


func test_years_never_go_backwards_and_it_ends_with_the_integration() -> void:
	var h := _history(3)
	var year := -1000000
	for e: Dictionary in h.events:
		assert_int(int(e["year"])).is_greater_equal(year)
		year = int(e["year"])
	assert_str(str(h.events[-1]["type"])).is_equal("integration")
	assert_int(h.events.size()).is_greater(40)


func test_every_fight_has_an_earlier_cause_between_the_same_peoples() -> void:
	for s in 8:
		var h := _history(s)
		for e: Dictionary in h.events:
			if not ["raid", "battle", "conquest"].has(str(e["type"])):
				continue
			var cause := _event(h, str(e["cause"]))
			assert_bool(cause.is_empty()).override_failure_message("%s has no cause" % e["id"]).is_false()
			assert_int(int(cause["year"])).is_less_equal(int(e["year"]))
			for p: String in e["peoples"]:
				assert_bool((cause["peoples"] as Array).has(p)).is_true()


func test_the_dead_do_nothing_after_they_die() -> void:
	for s in 8:
		var h := _history(s)
		for e: Dictionary in h.events:
			for fid: String in e["figures"]:
				var f: Dictionary = h.figures[fid]
				assert_int(int(e["year"])).is_greater_equal(int(f["born"]))
				if int(f["died"]) >= 0:
					assert_int(int(e["year"])).override_failure_message("%s acts in %s after dying" % [fid, e["id"]]).is_less_equal(int(f["died"]))


func test_every_artifact_has_a_maker_and_there_is_always_a_relic() -> void:
	for s in 20:
		var h := _history(s)
		assert_str(h.relic()).is_not_empty()
		for aid: String in h.artifacts:
			var a: Dictionary = h.artifacts[aid]
			assert_bool(h.figures.has(str(a["maker"]))).is_true()
			assert_str(str(_event(h, str(a["made"])).get("type", ""))).is_equal("craft")


func test_every_event_has_two_different_texts_with_nothing_missing() -> void:
	for s in 6:
		var h := _history(s)
		for e: Dictionary in h.events:
			var chronicle := str(e["chronicle"])
			var carving := str(e["carving"])
			assert_str(chronicle).is_not_empty()
			assert_str(carving).is_not_empty()
			assert_bool(chronicle.contains(HistoryGrammar.MISSING) or carving.contains(HistoryGrammar.MISSING)).override_failure_message(chronicle + " / " + carving).is_false()
			assert_str(carving).is_not_equal(chronicle)


func test_names_are_made_each_game_not_written_in_content() -> void:
	var written := ""
	for f in DirAccess.get_files_at("res://content/history/texts"):
		written += FileAccess.get_file_as_string("res://content/history/texts/" + f.trim_suffix(".remap"))
	written += FileAccess.get_file_as_string("res://content/history/history.tres")
	var h := _history(12)
	var names := {}
	for sid: String in h.sites:
		var n := str(h.sites[sid]["name"])
		if n == "":
			continue
		assert_int(n.length()).is_between(NamingLanguage.PLACE_MIN, NamingLanguage.PLACE_MAX)
		assert_bool(names.has(n)).override_failure_message("two places named " + n).is_false()
		names[n] = true
	for fid: String in h.figures:
		names[str(h.figures[fid]["name"])] = true
	for pid: String in h.peoples:
		names[str(h.peoples[pid]["name"])] = true
	for n: String in names:
		assert_bool(written.contains("\"%s\"" % n)).override_failure_message(n + " is written in content").is_false()


func test_a_history_survives_a_save() -> void:
	var h := _history(21)
	var again := History.from_dict(JSON.parse_string(JSON.stringify(h.to_dict())))
	assert_str(JSON.stringify(again.to_dict())).is_equal(JSON.stringify(h.to_dict()))



## Review finding: an artifact name's retries reused one meaning, so two artifacts could share a name.
func test_artifact_names_never_repeat() -> void:
	for s in 60:
		var h := _history(s)
		var seen := {}
		for aid: String in h.artifacts:
			var n := str(h.artifacts[aid]["name"])
			assert_bool(seen.has(n)).override_failure_message("seed %d repeats %s" % [s, n]).is_false()
			seen[n] = true


## Review finding: the usurping chance named a temperament in code; it is content now.
func test_each_temperament_sets_its_own_usurping_chance() -> void:
	for t: String in db.history.temperaments:
		assert_bool((db.history.temperaments[t] as Dictionary).has("usurp")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://rules/history/history_sim.gd").contains("\"raiders\"")).is_false()


## Play-through: "For Zedo Gušu the Maker made Mélu" read as one person. A comma parts them.
func test_a_made_for_carving_parts_the_two_names() -> void:
	var def: HistoryTextDef = db.history_texts["craft:for"]
	for t in def.carving:
		if t.begins_with("For #whom#"):
			assert_str(t).starts_with("For #whom#,")
