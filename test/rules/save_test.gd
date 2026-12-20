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
