extends GdUnitTestSuite


func test_repeating_a_trick_in_one_fight_counts_once() -> void:
	var hero := Traces.hero_after([Traces.LURE_TWICE])
	assert_int(hero.evidence.total("lured_strike:bell")).is_equal(1)


func test_practice_fights_never_count() -> void:
	var enc := Traces.run(Traces.BOTH, "practice1", 42, true)
	var ledger := EvidenceLedger.new()
	ledger.absorb(enc.deeds, enc.practice, 0)
	assert_dict(ledger.snapshot()).is_empty()


func test_feeding_the_same_log_twice_does_not_double_count() -> void:
	var enc := Traces.run(Traces.LURE)
	var ledger := EvidenceLedger.new()
	ledger.absorb(enc.deeds, false, 0)
	ledger.absorb(enc.deeds, false, 0)
	assert_int(ledger.total("lured_strike:bell")).is_equal(1)


func test_kills_without_player_credit_give_no_evidence() -> void:
	var enc := Traces.run(Traces.NEITHER)
	assert_int(enc.deeds.of_type("killed").size()).is_greater(0)  # the warden killed the moths
	var ledger := EvidenceLedger.new()
	ledger.absorb(enc.deeds, false, 0)
	assert_int(ledger.total("killed:moth_procession")).is_equal(0)


func test_noise_into_an_empty_slot_is_not_evidence() -> void:
	var enc := Scenarios.bell_orchard("e", 1)
	enc.act({"type": "throw_noise", "slot": 7})
	enc.end_turn()
	var ledger := EvidenceLedger.new()
	ledger.absorb(enc.deeds, false, 0)
	assert_dict(ledger.snapshot()).is_empty()


func test_resonance_amplifies_evidence() -> void:
	var enc := Traces.run(Traces.LURE)
	var ledger := EvidenceLedger.new()
	ledger.absorb(enc.deeds, false, 10)
	assert_int(ledger.total("lured_strike:bell")).is_equal(3)
