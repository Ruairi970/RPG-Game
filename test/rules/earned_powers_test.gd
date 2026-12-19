extends GdUnitTestSuite
## Each earned evolution must let the hero do something that was impossible before.


func _fight_with(actions: PackedStringArray) -> Encounter:
	var enc := Scenarios.bell_orchard("trial", 42)
	enc.granted_actions = actions
	return enc


func test_powers_need_to_be_learned() -> void:
	var enc := _fight_with(PackedStringArray())
	assert_str(enc.act({"type": "cast_sound", "slot": 5})["reason"]).is_equal("not_learned")
	assert_str(enc.act({"type": "shelter_swarm", "slot": 2})["reason"]).is_equal("not_learned")
	assert_str(enc.act({"type": "plant_silence"})["reason"]).is_equal("not_learned")


func test_borrowed_peal_lures_without_a_noisemaker_but_must_be_reclaimed() -> void:
	var enc := _fight_with(PackedStringArray(["cast_sound"]))
	assert_bool(enc.act({"type": "cast_sound", "slot": 5})["ok"]).is_true()
	assert_int(enc.noisemakers).is_equal(2)
	assert_int(enc.intent_of("warden").target_slot).is_equal(5)
	enc.end_turn()
	assert_int(enc.deeds.of_type("lured_strike").size()).is_equal(1)
	assert_str(enc.act({"type": "cast_sound", "slot": 4})["reason"]).is_equal("echo_not_reclaimed")
	# Walk to the echo at slot 5 to reclaim it: 1 -> 2 is blocked by nothing, then onwards.
	enc.act({"type": "move", "slot": 2})
	enc.end_turn()
	enc.act({"type": "move", "slot": 3, "depth": CombatLine.BACK})
	enc.act({"type": "move", "slot": 4})
	enc.end_turn()
	enc.act({"type": "move", "slot": 5})
	assert_bool(enc.is_echo_pending()).is_false()
	assert_bool(enc.act({"type": "cast_sound", "slot": 7})["ok"]).is_true()


func test_lantern_ribs_carries_the_swarm_and_draws_the_hunter() -> void:
	var enc := _fight_with(PackedStringArray(["shelter_swarm"]))
	enc.act({"type": "move", "slot": 2})
	assert_bool(enc.act({"type": "shelter_swarm", "slot": 3})["ok"]).is_true()
	assert_str(enc.sheltered_id()).is_equal("moths")
	assert_int(enc.intent_of("warden").target_slot).is_equal(2)  # the light is now the hero
	enc.end_turn()
	assert_int((enc.combatants["moths"] as Combatant).body.part("swarm").hp).is_equal(3)
	assert_int(enc.hero().body.part("torso").hp).is_equal(5)


func test_silence_can_be_planted_once_per_fight() -> void:
	var enc := _fight_with(PackedStringArray(["plant_silence"]))
	assert_bool(enc.act({"type": "plant_silence"})["ok"]).is_true()
	enc.end_turn()
	assert_str(enc.act({"type": "plant_silence"})["reason"]).is_equal("once_per_fight")


func test_silent_zone_absorbs_hits_and_blocks_lures() -> void:
	var enc := _fight_with(PackedStringArray(["plant_silence"]))
	var hero := enc.hero()
	# Put the hero next to the warden and plant the zone there.
	enc.line.move("hero", 5, CombatLine.FRONT)
	hero.slot = 5
	enc.act({"type": "plant_silence"})
	enc.act({"type": "throw_noise", "slot": 5})
	assert_int(enc.intent_of("warden").target_slot).is_equal(3)  # noise inside the zone lures nothing
	# Aim the warden into the zone directly, as if it had planned on the hero.
	enc.intent_of("warden").target_slot = 5
	enc.end_turn()
	assert_int(hero.body.part("torso").hp).is_equal(8)
	assert_int(enc.silence_store()).is_equal(3)
	enc.act({"type": "move", "slot": 4})
	var warden: Combatant = enc.combatants["warden"]
	assert_int(warden.body.part("torso").hp).is_equal(7)
	assert_int(enc.deeds.of_type("silence_released").size()).is_equal(1)
