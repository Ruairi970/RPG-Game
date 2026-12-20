extends GdUnitTestSuite
## Saves: versioned JSON, a bad file is reported and left untouched.

const SAVE_PATH := "user://test_hero_save.json"


func before_test() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)


func test_hero_round_trips() -> void:
	var hero := Hero.new("hero", "Róisín")
	hero.gain_xp(150)
	assert_int(SaveStore.save_hero(SAVE_PATH, hero, RngStreams.new(7))).is_equal(OK)
	var loaded := SaveStore.load_hero(SAVE_PATH)
	assert_bool(loaded["ok"]).is_true()
	assert_str(JSON.stringify((loaded["hero"] as Hero).to_dict())).is_equal(JSON.stringify(hero.to_dict()))


func test_corrupt_save_is_reported_and_left_untouched() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string("{not json")
	file.close()
	var loaded := SaveStore.load_hero(SAVE_PATH)
	assert_bool(loaded["ok"]).is_false()
	assert_str(loaded["error"]).is_equal("corrupt")
	assert_str(FileAccess.get_file_as_string(SAVE_PATH)).is_equal("{not json")


func test_future_save_versions_are_refused() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 99, "hero": {}, "rng": {}}))
	file.close()
	assert_str(SaveStore.load_hero(SAVE_PATH)["error"]).is_equal("unsupported_version_99")


func test_a_zone_saves_and_loads_with_its_hero() -> void:
	var db := ContentDB.load_default()
	var hero := Hero.create(db, "hero", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero
	var zone := Zones.build("church_bay", hero, db)
	zone.act({"type": "wait"})
	zone.act({"type": "step", "to": zone.hero().pos + Vector2i(1, -1)})
	assert_int(SaveStore.save_game(SAVE_PATH, hero, RngStreams.new(7), zone)).is_equal(OK)
	var loaded := SaveStore.load_game(SAVE_PATH, db)
	assert_bool(loaded["ok"]).is_true()
	var back: Zone = loaded["zone"]
	assert_str(JSON.stringify(back.to_dict())).is_equal(JSON.stringify(zone.to_dict()))
	assert_object(back.hero_data).is_same(loaded["hero"])
	assert_object((back.hero().get_part("Anatomy") as Anatomy).body).is_same((loaded["hero"] as Hero).body)


const WORLD_DIR := "user://test_world_save"


func _clean_world_dir() -> void:
	for name in ["hero.json", "world.json", "hero.json.tmp", "world.json.tmp"]:
		var p := "%s/%s" % [WORLD_DIR, name]
		if DirAccess.dir_exists_absolute(p):
			DirAccess.remove_absolute(p)
		elif FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	DirAccess.make_dir_recursive_absolute(WORLD_DIR)


func _world() -> World:
	var db := ContentDB.load_default()
	var hero := Hero.create(db, "hero", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero
	return World.new_game(hero, db, "church_bay", 6 * 60 + 10)


func test_save_after_crossing_restores_both_zones() -> void:
	_clean_world_dir()
	var w := _world()
	w.active.hero().pos = Vector2i(0, 1)
	w.active.plan_all()
	assert_bool(w.act({"type": "step", "to": Vector2i(-1, 1)})["ok"]).is_true()
	assert_int(SaveStore.save_world(WORLD_DIR, w.hero_data, RngStreams.new(7), w)).is_equal(OK)
	var loaded := SaveStore.load_world(WORLD_DIR, w.db)
	assert_bool(loaded["ok"]).is_true()
	var back: World = loaded["world"]
	assert_str(back.active.id).is_equal("brockley")
	assert_bool(back.frozen.has("church_bay")).is_true()
	assert_object(back.hero_data).is_same(loaded["hero"])
	# Walking back gives the same world whether or not it was saved in between.
	for x: World in [w, back]:
		for i in 120:
			x.act({"type": "wait"})
		assert_bool(x.act({"type": "step", "to": Vector2i(x.active.grid.width, 1)})["ok"]).is_true()
	assert_str(JSON.stringify(back.to_dict())).is_equal(JSON.stringify(w.to_dict()))
	assert_str(JSON.stringify(back.hero_data.to_dict())).is_equal(JSON.stringify(w.hero_data.to_dict()))


func test_world_save_is_byte_identical_after_reload() -> void:
	_clean_world_dir()
	var w := _world()
	w.act({"type": "wait"})
	assert_int(SaveStore.save_world(WORLD_DIR, w.hero_data, RngStreams.new(7), w)).is_equal(OK)
	assert_bool(FileAccess.file_exists(WORLD_DIR + "/hero.json")).is_true()
	assert_bool(FileAccess.file_exists(WORLD_DIR + "/world.json")).is_true()
	var hero_file := JSON.parse_string(FileAccess.get_file_as_string(WORLD_DIR + "/hero.json")) as Dictionary
	assert_bool(hero_file.has("world")).is_false()
	var back: World = SaveStore.load_world(WORLD_DIR, w.db)["world"]
	assert_str(JSON.stringify(back.to_dict())).is_equal(JSON.stringify(w.to_dict()))


func test_q3_single_file_save_still_loads() -> void:
	var db := ContentDB.load_default()
	var hero := Hero.create(db, "hero", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero
	var zone := Zones.build("church_bay", hero, db)
	zone.act({"type": "wait"})
	assert_int(SaveStore.save_game(SAVE_PATH, hero, RngStreams.new(7), zone)).is_equal(OK)
	var loaded := SaveStore.load_world(SAVE_PATH, db)
	assert_bool(loaded["ok"]).is_true()
	var back: World = loaded["world"]
	assert_str(back.active.id).is_equal("church_bay")
	assert_str(JSON.stringify(back.active.to_dict())).is_equal(JSON.stringify(zone.to_dict()))
	assert_bool(back.frozen.is_empty()).is_true()


func test_failed_world_write_keeps_the_old_save() -> void:
	_clean_world_dir()
	var w := _world()
	assert_int(SaveStore.save_world(WORLD_DIR, w.hero_data, RngStreams.new(7), w)).is_equal(OK)
	var old_hero := FileAccess.get_file_as_string(WORLD_DIR + "/hero.json")
	var old_world := FileAccess.get_file_as_string(WORLD_DIR + "/world.json")
	w.act({"type": "wait"})
	w.hero_data.gain_xp(50)
	DirAccess.make_dir_absolute(WORLD_DIR + "/world.json.tmp")  # the world file can't be written
	assert_int(SaveStore.save_world(WORLD_DIR, w.hero_data, RngStreams.new(7), w)).is_not_equal(OK)
	assert_str(FileAccess.get_file_as_string(WORLD_DIR + "/hero.json")).is_equal(old_hero)
	assert_str(FileAccess.get_file_as_string(WORLD_DIR + "/world.json")).is_equal(old_world)
	DirAccess.remove_absolute(WORLD_DIR + "/world.json.tmp")
