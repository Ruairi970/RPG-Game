extends GdUnitTestSuite


func test_line_attacks_hit_front_before_back() -> void:
	var line := CombatLine.new()
	line.place("back_thing", 2, CombatLine.BACK)
	assert_str(line.first_in_slot(2)).is_equal("back_thing")
	line.place("front_thing", 2, CombatLine.FRONT)
	assert_str(line.first_in_slot(2)).is_equal("front_thing")
	assert_bool(line.place("third", 2, CombatLine.FRONT)).is_false()
	assert_bool(CombatLine.in_bounds(8, CombatLine.FRONT)).is_false()


func test_intents_are_telegraphed_before_they_resolve() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	var intent := enc.intent_of("warden")
	assert_str(intent.kind).is_equal(Intent.ATTACK)
	assert_int(intent.target_slot).is_equal(3)  # drawn to the warm light of the moths
	assert_str(intent.intended_victim_id).is_equal("moths")


func test_sound_hunters_reaim_at_player_noise() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	enc.act({"type": "throw_noise", "slot": 5})
	var intent := enc.intent_of("warden")
	assert_int(intent.target_slot).is_equal(5)
	assert_str(intent.cause).is_equal(Intent.CAUSE_PLAYER_NOISE)
	enc.end_turn()
	assert_int(enc.deeds.of_type("lured_strike").size()).is_equal(1)
	assert_int((enc.combatants["moths"] as Combatant).body.part("swarm").hp).is_equal(3)


func test_guarding_takes_the_hit_and_records_an_interception() -> void:
	var enc := Traces.run(Traces.PROTECT)
	var hero := enc.hero()
	assert_int(hero.body.part("torso").hp).is_equal(5)
	assert_bool((enc.combatants["moths"] as Combatant).is_alive()).is_true()
	assert_int(enc.deeds.of_type("intercepted").size()).is_equal(1)


func test_brace_halves_the_next_hit() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	(enc.combatants["moths"] as Combatant).body.part("swarm").hp = 0  # no warm light
	enc.combatants.erase("moths")
	enc.line.remove("moths")
	enc.end_turn()  # re-plan onto the hero
	enc.act({"type": "brace"})
	enc.end_turn()
	assert_int(enc.hero().body.part("torso").hp).is_equal(8 - 1)


func test_two_actions_per_turn() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	assert_bool(enc.act({"type": "brace"})["ok"]).is_true()
	assert_bool(enc.act({"type": "brace"})["ok"]).is_true()
	assert_str(enc.act({"type": "brace"})["reason"]).is_equal("no_actions_left")
	enc.end_turn()
	assert_int(enc.actions_left).is_equal(Encounter.ACTIONS_PER_TURN)


func test_moves_are_one_slot_and_need_a_working_leg() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	assert_str(enc.act({"type": "move", "slot": 3})["reason"]).is_equal("out_of_reach")
	var body := enc.hero().body
	body.take_damage("leg_l", 99)
	assert_bool(enc.act({"type": "move", "slot": 0})["ok"]).is_true()  # one leg still works
	body.take_damage("leg_r", 99)
	assert_str(enc.act({"type": "move", "slot": 1})["reason"]).is_equal("cannot_walk")
	assert_bool(body.part("leg_r").wounds.has("crippled")).is_true()


func test_aimed_strikes_damage_the_chosen_part() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	var warden: Combatant = enc.combatants["warden"]
	enc.hero().slot = 5
	enc.line.move("hero", 5, CombatLine.FRONT)
	assert_bool(enc.act({"type": "strike", "slot": 6, "part": "leg_l"})["ok"]).is_true()
	assert_int(warden.body.part("leg_l").hp).is_equal(3)
	assert_int(warden.body.part("torso").hp).is_equal(10)


func test_losing_a_vital_part_is_death() -> void:
	var body := Body.humanoid()
	body.take_damage("arm_l", 99)
	assert_bool(body.is_dead()).is_false()
	body.take_damage("head", 99)
	assert_bool(body.is_dead()).is_true()


func test_hero_death_ends_the_encounter_in_defeat() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	enc.hero().body.part("torso").hp = 1
	enc.act({"type": "move", "slot": 2})
	enc.act({"type": "guard", "slot": 3})
	enc.end_turn()
	assert_str(enc.outcome).is_equal(Encounter.OUTCOME_DEFEAT)
	assert_str(enc.act({"type": "brace"})["reason"]).is_equal("encounter_over")


func test_content_validation_flags_bad_data() -> void:
	var db := ContentDB.new()
	var bad := EvolutionDef.new()
	bad.id = "lonely_hybrid"
	bad.tier = EvolutionDef.TIER_HYBRID
	bad.requires_all = PackedStringArray(["one:thing"])
	bad.excludes = PackedStringArray(["ghost"])
	db.add_evolution(bad)
	db.add_evolution(bad)
	db.validate()
	assert_int(db.errors.size()).is_equal(4)  # duplicate, hybrid needs two, unknown exclude, no explanation
