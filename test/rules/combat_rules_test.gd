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
	enc.act({"type": "throw_noise", "slot": 4})
	var lured := enc.deeds.of_type("lured_strike")
	assert_int(lured.size()).is_equal(1)
	assert_str(lured[0]["target"]).is_equal("bell")
	assert_int((enc.combatants["moths"] as Combatant).body.part("swarm").hp).is_equal(3)
	# The lure is spent: the warden's next shown attack goes back to the light.
	assert_int(enc.intent_of("warden").target_slot).is_equal(3)


func test_guarding_takes_the_hit_and_records_an_interception() -> void:
	var enc := Traces.run(Traces.PROTECT)
	var hero := enc.hero()
	assert_int(hero.body.part("torso").hp).is_equal(5)
	assert_bool((enc.combatants["moths"] as Combatant).is_alive()).is_true()
	assert_int(enc.deeds.of_type("intercepted").size()).is_equal(1)


func test_brace_halves_the_next_hit() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	enc.act({"type": "guard", "slot": 3})  # take the first hit for the moths: 8 -> 5
	enc.act({"type": "brace"})  # the warden still aims at slot 3, where the hero now stands
	assert_int(enc.hero().body.part("torso").hp).is_equal(5 - 1)


func test_one_action_per_round_in_speed_order() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	assert_array(Array(enc.turn_order())).is_equal(["hero", "warden"])
	assert_bool(enc.is_hero_turn()).is_true()
	assert_bool(enc.act({"type": "brace"})["ok"]).is_true()
	# The warden has acted and it is the hero's turn again, in round 2.
	assert_int(enc.turn).is_equal(2)
	assert_bool(enc.is_hero_turn()).is_true()


func test_faster_enemies_act_before_the_hero_after_round_one() -> void:
	var enc := Scenarios.patrol_hall("p", 1)
	assert_bool(enc.is_hero_turn()).is_true()  # round 1: you see them coming
	assert_array(Array(enc.turn_order())).is_equal(["hero", "hound_a", "hound_b"])
	enc.act({"type": "brace"})
	assert_array(Array(enc.turn_order())).is_equal(["hound_a", "hound_b", "hero"])


func test_ambush_puts_the_hero_last_in_round_one() -> void:
	var enc := Scenarios.bell_orchard("e", 1, false, null, {"ambush": true})
	# The warden already struck the moths before the hero could act.
	assert_int((enc.combatants["moths"] as Combatant).body.part("swarm").hp).is_equal(0)
	assert_bool(enc.is_hero_turn()).is_true()


func test_hounds_bleed_the_part_they_bite() -> void:
	var enc := Scenarios.patrol_hall("p", 1)
	enc.end_turn()  # round 1: both hounds bite leg_l, then it bleeds
	enc.end_turn()
	var hero := enc.hero()
	assert_int(enc.deeds.of_type("bled").size()).is_greater(0)
	assert_int(hero.body.part("leg_l").hp).is_less(3)


func test_moves_are_one_slot_and_need_a_working_leg() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	assert_str(enc.act({"type": "move", "slot": 0})["reason"]).is_equal("out_of_reach")
	var body := enc.hero().body
	body.take_damage("leg_l", 99)
	assert_bool(enc.act({"type": "move", "slot": 1})["ok"]).is_true()  # one leg still works
	body.take_damage("leg_r", 99)
	assert_str(enc.act({"type": "move", "slot": 0})["reason"]).is_equal("cannot_walk")
	assert_bool(body.part("leg_r").wounds.has("crippled")).is_true()


func test_aimed_strikes_damage_the_chosen_part() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	var warden: Combatant = enc.combatants["warden"]
	assert_bool(enc.act({"type": "strike", "slot": 5, "part": "leg_l"})["ok"]).is_true()
	assert_int(warden.body.part("leg_l").hp).is_equal(2)
	assert_int(warden.body.part("torso").hp).is_equal(6)


func test_strikes_need_the_right_ranks() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	assert_str(enc.act({"type": "strike", "slot": 6})["reason"]).is_equal("out_of_reach")  # their rank 3
	enc.act({"type": "move", "slot": 1})  # your rank 3
	assert_str(enc.act({"type": "strike", "slot": 5})["reason"]).is_equal("wrong_rank")


func test_nobody_crosses_to_the_other_side() -> void:
	var enc := Scenarios.patrol_hall("p", 1)
	enc.act({"type": "move", "slot": 3})
	assert_str(enc.act({"type": "move", "slot": 4})["reason"]).is_equal("enemy_side")


func test_enemies_step_forward_when_the_front_one_falls() -> void:
	var enc := Scenarios.patrol_hall("p", 1)
	(enc.combatants["hound_a"] as Combatant).body.part("torso").hp = 2
	enc.act({"type": "strike", "slot": 4})
	assert_bool((enc.combatants["hound_a"] as Combatant).is_alive()).is_false()
	assert_int((enc.combatants["hound_b"] as Combatant).slot).is_equal(4)


func test_losing_a_vital_part_is_death() -> void:
	var body := Body.humanoid()
	body.take_damage("arm_l", 99)
	assert_bool(body.is_dead()).is_false()
	body.take_damage("head", 99)
	assert_bool(body.is_dead()).is_true()


func test_deaths_door_then_death() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	enc.hero().body.part("torso").hp = 1
	enc.act({"type": "guard", "slot": 3})  # the warden's 3 would destroy the torso
	assert_bool(enc.at_deaths_door()).is_true()
	assert_int(enc.hero().body.part("torso").hp).is_equal(1)
	assert_str(enc.outcome).is_equal(Encounter.OUTCOME_ONGOING)
	assert_int(enc.deeds.of_type("deaths_door").size()).is_equal(1)
	enc.act({"type": "brace"})  # still in the warden's path: the next vital blow kills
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
