extends GdUnitTestSuite
## Each earned evolution must let the hero do something that was impossible before.


func _fight_with(actions: PackedStringArray) -> Encounter:
	var enc := Scenarios.bell_orchard("trial", 42)
	enc.granted_actions = actions
	return enc


func test_powers_need_to_be_learned() -> void:
	var enc := _fight_with(PackedStringArray())
	assert_str(enc.act({"type": "cast_sound", "slot": 1})["reason"]).is_equal("not_learned")
	assert_str(enc.act({"type": "shelter_swarm", "slot": 3})["reason"]).is_equal("not_learned")
	assert_str(enc.act({"type": "plant_silence"})["reason"]).is_equal("not_learned")


func test_borrowed_peal_lures_without_a_noisemaker_but_must_be_reclaimed() -> void:
	var enc := _fight_with(PackedStringArray(["cast_sound"]))
	assert_str(enc.act({"type": "cast_sound", "slot": 5})["reason"]).is_equal("enemy_side")
	assert_bool(enc.act({"type": "cast_sound", "slot": 1})["ok"]).is_true()
	assert_int(enc.noisemakers).is_equal(2)
	# The warden swung at the echo behind you instead of the moths.
	assert_int(enc.deeds.of_type("enemy_missed").size()).is_equal(1)
	assert_int((enc.combatants["moths"] as Combatant).body.part("swarm").hp).is_equal(3)
	assert_str(enc.act({"type": "cast_sound", "slot": 0})["reason"]).is_equal("echo_not_reclaimed")
	enc.act({"type": "move", "slot": 1})
	assert_bool(enc.is_echo_pending()).is_false()
	assert_bool(enc.act({"type": "cast_sound", "slot": 0})["ok"]).is_true()


func test_lantern_ribs_carries_the_swarm_and_draws_the_hunter() -> void:
	var enc := _fight_with(PackedStringArray(["shelter_swarm"]))
	assert_bool(enc.act({"type": "shelter_swarm", "slot": 3})["ok"]).is_true()
	assert_str(enc.sheltered_id()).is_equal("moths")
	assert_int((enc.combatants["moths"] as Combatant).body.part("swarm").hp).is_equal(3)
	assert_int(enc.hero().body.part("torso").hp).is_equal(5)  # the light is now the hero


func test_silence_can_be_planted_once_per_fight() -> void:
	var enc := _fight_with(PackedStringArray(["plant_silence"]))
	assert_bool(enc.act({"type": "plant_silence"})["ok"]).is_true()
	assert_str(enc.act({"type": "plant_silence"})["reason"]).is_equal("once_per_fight")


func test_silent_zone_absorbs_hits_and_blocks_lures() -> void:
	var enc := _fight_with(PackedStringArray(["plant_silence"]))
	var hero := enc.hero()
	var warden: Combatant = enc.combatants["warden"]
	# Moths gone; hero at rank 1 (slot 3), warden stepped up to their rank 1 (slot 4).
	enc.combatants.erase("moths")
	enc.line.remove("moths")
	enc.line.remove("bell")
	enc.props.clear()
	enc.line.move("hero", 3, CombatLine.FRONT)
	hero.slot = 3
	enc.line.move("warden", 4, CombatLine.FRONT)
	warden.slot = 4
	enc.intent_of("warden").target_slot = 3
	enc.act({"type": "plant_silence"})  # the warden swings into the zone
	assert_int(hero.body.part("torso").hp).is_equal(8)
	assert_int(enc.silence_store()).is_equal(3)
	enc.intent_of("warden").target_slot = 3
	enc.act({"type": "throw_noise", "slot": 3})  # noise inside the zone lures nothing
	assert_int(enc.silence_store()).is_equal(6)
	enc.act({"type": "move", "slot": 2})  # step out: the stored blows burst on both sides
	assert_int(warden.body.part("torso").hp).is_equal(0)
	assert_int(enc.deeds.of_type("silence_released").size()).is_equal(1)
