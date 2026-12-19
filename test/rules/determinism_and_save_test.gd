extends GdUnitTestSuite

const SAVE_PATH := "user://test_hero_save.json"

var engine: OfferEngine


func before_test() -> void:
	engine = OfferEngine.new(ContentDB.load_default())
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)


func _offer_run(seed_value: int) -> Dictionary:
	var streams := RngStreams.new(seed_value)
	var enc := Traces.run(Traces.BOTH, "enc1", seed_value)
	var hero := Hero.new("hero")
	hero.evidence.absorb(enc.deeds, false, 0)
	var offer := hero.open_offer(engine, streams.stream("offer"))
	return {"deeds": enc.deeds.entries, "offer": offer, "next_draw": streams.stream("offer").randi()}


func test_same_trace_and_seed_replay_identically() -> void:
	var a := _offer_run(7)
	var b := _offer_run(7)
	assert_str(JSON.stringify(a["deeds"])).is_equal(JSON.stringify(b["deeds"]))
	assert_str(JSON.stringify(a["offer"])).is_equal(JSON.stringify(b["offer"]))
	assert_int(a["next_draw"]).is_equal(b["next_draw"])


func test_cosmetic_draws_do_not_change_offers() -> void:
	var streams := RngStreams.new(7)
	for i in 50:
		streams.stream("cosmetic").randi()
	var hero := Traces.hero_after([Traces.NEITHER], 7)
	var with_noise := hero.open_offer(engine, streams.stream("offer"))
	var clean := Traces.hero_after([Traces.NEITHER], 7).open_offer(engine, RngStreams.new(7).stream("offer"))
	assert_str(JSON.stringify(with_noise["choices"])).is_equal(JSON.stringify(clean["choices"]))


func test_reopening_a_pending_offer_does_not_reroll_it() -> void:
	var hero := Traces.hero_after([Traces.NEITHER])
	var first := hero.open_offer(engine, RngStreams.new(1).stream("offer"))
	var second := hero.open_offer(engine, RngStreams.new(999).stream("offer"))
	assert_str(second["id"]).is_equal(first["id"])
	assert_str(JSON.stringify(second["choices"])).is_equal(JSON.stringify(first["choices"]))


func test_save_and_reload_mid_offer_then_confirm_once() -> void:
	var streams := RngStreams.new(42)
	var hero := Traces.hero_after([Traces.BOTH])
	var offer := hero.open_offer(engine, streams.stream("offer"))
	var expected_next := RngStreams.from_dict(streams.to_dict()).stream("offer").randi()
	assert_int(SaveStore.save_hero(SAVE_PATH, hero, streams)).is_equal(OK)

	var loaded := SaveStore.load_hero(SAVE_PATH)
	assert_bool(loaded["ok"]).is_true()
	var restored: Hero = loaded["hero"]
	assert_str(restored.pending_offer["id"]).is_equal(offer["id"])
	assert_array(Array(Traces.offered_ids(restored.pending_offer))).is_equal(Array(Traces.offered_ids(offer)))
	assert_int((loaded["rng"] as RngStreams).stream("offer").randi()).is_equal(expected_next)

	assert_bool(restored.accept(offer["id"], "hush_orchard")).is_true()
	assert_bool(restored.accept(offer["id"], "hush_orchard")).is_false()  # second confirm is harmless
	assert_bool(restored.accept(offer["id"], "borrowed_peal")).is_false()
	assert_array(Array(restored.evolutions)).is_equal(["hush_orchard"])
	assert_int(restored.evidence.total("lured_strike:bell")).is_equal(1)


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
