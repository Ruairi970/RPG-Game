extends GdUnitTestSuite
## M4 gate: the creator, bloodlines and skills by use.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(origin: String, body_kind: String, bloodline: String, traits: PackedStringArray = []) -> Hero:
	# Base attributes (no creation points placed), so these tests see only the creator's rules.
	var made := Hero.create(db, "h", "Test", origin, body_kind, traits, bloodline, "", {"str": 0})
	assert_bool(made["ok"]).is_true()
	return made["hero"]


func _fight(scenario: String, hero: Hero, extra: Dictionary = {}) -> Encounter:
	var effects := hero.effects(db)
	var options := {"hero_effects": effects, "speed_mod": hero.mod(db, "speed"), "can_moult": effects.has("moult")}
	options.merge(extra, true)
	return Scenarios.build(scenario, "t", 42, hero.body, options)


func _run(enc: Encounter, trace: Array) -> void:
	for step: Variant in trace:
		var result := enc.act(step)
		assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [step, result["reason"]]).is_true()


func _campaign(origin: String, body_kind: String, bloodline: String) -> Campaign:
	var campaign := Campaign.new(42)
	assert_str(campaign.create_hero("Test", origin, body_kind, PackedStringArray(), bloodline)).is_empty()
	return campaign


func _play(campaign: Campaign, trace: Array) -> void:
	assert_str(DevTraces.play(campaign, trace)).is_empty()


func test_creator_content_is_valid() -> void:
	assert_array(Array(db.errors)).is_empty()
	assert_int(db.options_of(CreationOption.KIND_ORIGIN).size()).is_equal(4)
	assert_int(db.options_of(CreationOption.KIND_BODY).size()).is_equal(3)
	assert_int(db.options_of(CreationOption.KIND_TRAIT).size()).is_equal(10)
	assert_int(db.options_of(CreationOption.KIND_BLOODLINE).size()).is_equal(3)


func test_trait_points_must_balance() -> void:
	var rich := PackedStringArray(["night_eyed", "quick_hands"])  # 4 points
	assert_str(Hero.validate_build(db, "butcher", "kiln_set", rich, "moultkin")).is_equal("over_budget")
	assert_str(Hero.validate_build(db, "butcher", "ordinary", rich, "moultkin")).is_empty()  # ordinary adds 1
	assert_str(Hero.validate_build(db, "butcher", "kiln_set", rich + PackedStringArray(["loud"]), "moultkin")).is_empty()
	assert_str(Hero.validate_build(db, "butcher", "kiln_set", PackedStringArray(["loud", "loud"]), "moultkin")).is_equal("bad_trait")


func test_every_origin_body_and_bloodline_answers_the_first_threat() -> void:
	for origin in db.options_of(CreationOption.KIND_ORIGIN):
		for body_kind in db.options_of(CreationOption.KIND_BODY):
			for bloodline in db.options_of(CreationOption.KIND_BLOODLINE):
				var enc := _fight("bell_orchard", _hero(origin, body_kind, bloodline))
				for step: Variant in DevTraces.WIN_ORCHARD:
					enc.act(step)
				assert_str(enc.outcome).override_failure_message("%s/%s/%s" % [origin, body_kind, bloodline]).is_equal(Encounter.OUTCOME_VICTORY)


func test_bodies_and_traits_change_the_rules() -> void:
	assert_int(_hero("butcher", "kiln_set", "moultkin").body.part("torso").max_hp).is_equal(10)
	assert_int(_hero("butcher", "reed_bodied", "moultkin").body.part("torso").max_hp).is_equal(6)
	assert_int(_fight("bell_orchard", _hero("butcher", "reed_bodied", "moultkin")).hero().speed).is_equal(5)
	var knee := _fight("bell_orchard", _hero("butcher", "ordinary", "moultkin", PackedStringArray(["bad_knee"])))
	assert_str(knee.act({"type": "move", "slot": 1})["reason"]).is_equal("bad_knee")
	var loud := _fight("bell_orchard", _hero("butcher", "ordinary", "moultkin", PackedStringArray(["loud"])))
	loud.act({"type": "move", "slot": 1})  # the step is heard: the warden swings at it
	assert_int(loud.hero().body.part("torso").hp).is_equal(5)


func test_electrician_arcs_into_any_rank_once() -> void:
	var enc := _fight("bell_orchard", _hero("electrician", "ordinary", "afterimage"))
	_run(enc, [{"type": "arc", "slot": 5}])
	assert_int((enc.combatants["warden"] as Combatant).body.part("torso").hp).is_equal(5)
	assert_str(enc.act({"type": "arc", "slot": 5})["reason"]).is_equal("once_per_fight")


func test_paramedic_stabilises_out_of_deaths_door() -> void:
	var enc := _fight("bell_orchard", _hero("paramedic", "ordinary", "afterimage"))
	enc.hero().body.part("torso").hp = 1
	_run(enc, [{"type": "guard", "slot": 3}])
	assert_bool(enc.at_deaths_door()).is_true()
	_run(enc, [{"type": "stabilise", "slot": 3}])
	# The warden's next blow lands, but stabilised you are back on this side of the door.
	assert_str(enc.outcome).is_equal(Encounter.OUTCOME_ONGOING)
	assert_int(enc.deeds.of_type("stabilised").size()).is_equal(1)
	assert_int(enc.deeds.of_type("deaths_door").size()).is_equal(2)


func test_tram_driver_shoves_the_front_enemy_back() -> void:
	var enc := _fight("patrol_hall", _hero("tram_driver", "ordinary", "afterimage"))
	_run(enc, [{"type": "move", "slot": 3}, {"type": "shove"}])
	assert_int((enc.combatants["hound_a"] as Combatant).slot).is_equal(5)
	assert_int((enc.combatants["hound_b"] as Combatant).slot).is_equal(4)


func test_butcher_hamstrings_so_the_enemy_acts_last() -> void:
	var enc := _fight("patrol_hall", _hero("butcher", "ordinary", "moultkin"))
	_run(enc, [{"type": "hamstring", "slot": 4}])
	assert_int((enc.combatants["hound_a"] as Combatant).body.part("leg_l").hp).is_equal(0)  # 2 + 1 limb bonus
	assert_str(enc.turn_order()[-1]).is_equal("hound_a")


func test_coppervein_pulses_the_bell_but_hounds_sense_it() -> void:
	var enc := _fight("bell_orchard", _hero("butcher", "ordinary", "coppervein"))
	_run(enc, [{"type": "pulse", "slot": 4}])
	assert_int(enc.noisemakers).is_equal(2)
	assert_int(enc.deeds.of_type("lured_strike").size()).is_equal(1)
	var hall := _fight("patrol_hall", _hero("butcher", "ordinary", "coppervein"))
	hall.end_turn()
	assert_int(int(hall.deeds.of_type("enemy_struck")[0]["damage"])).is_equal(2)  # a bite of 1, +1 for the copper


func test_afterimage_recall_leaves_an_echo_that_can_hurt_allies() -> void:
	var enc := _fight("bell_orchard", _hero("butcher", "ordinary", "afterimage"))
	(enc.combatants["moths"] as Combatant).body.part("swarm").hp = 3
	_run(enc, [{"type": "guard", "slot": 3}])  # now at slot 3; moths behind
	enc.line.move("moths", 3, CombatLine.BACK)
	_run(enc, [{"type": "recall"}])
	assert_int(enc.hero().slot).is_equal(2)
	assert_int(enc.deeds.of_type("echo_struck").size()).is_equal(1)
	var lag_hero := _hero("butcher", "ordinary", "afterimage")
	lag_hero.awakening = "lag"
	var lag := _fight("bell_orchard", lag_hero)
	_run(lag, [{"type": "move", "slot": 1}, {"type": "recall"}])
	assert_int(lag.deeds.of_type("echo_struck").size()).is_equal(0)  # their rank 1 holds only the bell


func test_moultkin_moults_instead_of_deaths_door_once() -> void:
	var enc := _fight("bell_orchard", _hero("butcher", "ordinary", "moultkin"))
	enc.hero().body.part("torso").hp = 1
	enc.hero().body.part("leg_l").hp = 0
	_run(enc, [{"type": "guard", "slot": 3}])
	assert_bool(enc.moulted).is_true()
	assert_int(enc.hero().body.part("torso").hp).is_equal(8)
	assert_int(enc.hero().body.part("leg_l").hp).is_equal(4)
	_run(enc, [{"type": "brace"}])  # soft: 3 + 1, halved by brace = 2
	assert_int(enc.hero().body.part("torso").hp).is_equal(6)


func test_bloodline_awakens_the_way_you_fight() -> void:
	var lurer := _hero("butcher", "ordinary", "coppervein")
	lurer.evidence.absorb(Traces.run(Traces.LURE).deeds, false, 0)
	lurer.line_points = Hero.LINE_THRESHOLD
	assert_str(lurer.check_awakening(db)).is_equal("false_pulse")
	var guard := _hero("butcher", "ordinary", "coppervein")
	guard.evidence.absorb(Traces.run(Traces.PROTECT).deeds, false, 0)
	guard.line_points = Hero.LINE_THRESHOLD - 1
	assert_str(guard.check_awakening(db)).is_empty()  # not yet over the threshold
	guard.line_points += 1
	assert_str(guard.check_awakening(db)).is_equal("earthed")


func test_false_pulse_holds_a_lure_for_one_more_swing() -> void:
	var hero := _hero("butcher", "ordinary", "coppervein")
	hero.awakening = "false_pulse"
	var enc := _fight("bell_orchard", hero)
	_run(enc, [{"type": "throw_noise", "slot": 4}])
	assert_int(enc.intent_of("warden").target_slot).is_equal(4)  # still on the bell
	_run(enc, [{"type": "brace"}])
	assert_int(enc.deeds.of_type("lured_strike").size()).is_equal(2)


func test_skills_grow_by_use_and_unlock_techniques() -> void:
	var hero := _hero("butcher", "ordinary", "moultkin")
	assert_int(hero.skill_rank("melee")).is_equal(1)
	assert_bool(hero.effects(db).has("long_reach")).is_false()
	assert_array(Array(hero.add_skill_uses({"melee": 5}))).is_equal(["melee"])
	assert_bool(hero.effects(db).has("long_reach")).is_true()
	var enc := _fight("bell_orchard", hero)
	_run(enc, [{"type": "move", "slot": 1}, {"type": "strike", "slot": 5}])  # from rank 3
	assert_int(enc.skill_uses["melee"]).is_equal(1)


func test_skill_uses_are_capped_per_fight() -> void:
	var enc := _fight("patrol_hall", _hero("butcher", "kiln_set", "moultkin"))
	for i in 6:
		if enc.outcome == Encounter.OUTCOME_ONGOING:
			enc.act({"type": "strike", "slot": 4})
	assert_int(enc.skill_uses["melee"]).is_less_equal(Encounter.SKILL_CAP_PER_FIGHT)


func test_origin_kit_is_free_and_not_refundable() -> void:
	var campaign := _campaign("paramedic", "ordinary", "afterimage")
	assert_int(int(campaign.provisions["bandage"])).is_equal(2)
	assert_str(campaign.unbuy("bandage")).is_equal("not_bought")
	assert_int(campaign.settlement.salvage).is_equal(Settlement.STARTING_SALVAGE)


func test_three_builds_clear_the_sluice_differently_on_one_seed() -> void:
	# The Lineman: electrician, Coppervein, Signal Loft. Pulses the bell, never meets the hounds.
	var lineman := _campaign("electrician", "reed_bodied", "coppervein")
	_play(lineman, DevTraces.SCAVENGE + ["build:signal_loft:0", "depart", "go:concourse", "go:ticket_hall", "go:signal_box",
		"speaker", "go:ticket_hall", "go:concourse", "go:platform",
		{"type": "pulse", "slot": 4}, {"type": "strike", "slot": 5}, {"type": "pulse", "slot": 4},
		{"type": "strike", "slot": 5}, {"type": "strike", "slot": 5}])
	_play(lineman, ["go:patrol_hall", "go:conservatory", "sluice"])
	# The Conductor: tram driver, Afterimage, Rain Garden. No fights; home over the overpass.
	var conductor := _campaign("tram_driver", "ordinary", "afterimage")
	_play(conductor, ["build:rain_garden:0", "depart", "go:concourse", "go:flooded_track", "go:tunnel",
		"go:conservatory", "sluice", "go:overpass", "go:concourse", "go:gate", "home"])
	# The Slaughterman: butcher, Moultkin, no building. Fights through both rooms.
	var slaughter := _campaign("butcher", "kiln_set", "moultkin")
	_play(slaughter, DevTraces.TO_ORCHARD + DevTraces.WIN_ORCHARD + ["go:patrol_hall",
		{"type": "hamstring", "slot": 4}, {"type": "strike", "slot": 4}, {"type": "strike", "slot": 4},
		{"type": "strike", "slot": 4}, {"type": "strike", "slot": 4}])
	if slaughter.state == Campaign.STATE_OFFER:
		_play(slaughter, ["defer"])
	_play(slaughter, ["go:conservatory", "sluice"])
	for c: Campaign in [lineman, conductor, slaughter]:
		assert_bool(c.district.sluice_open).is_true()
	assert_bool(lineman.encounter.deeds.of_type("pulsed").size() > 0).is_true()
	assert_object(conductor.encounter).is_null()
	assert_bool(slaughter.district.cleared.has("patrol_hall")).is_true()
	assert_bool(lineman.district.cleared.has("patrol_hall")).is_false()
