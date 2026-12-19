extends GdUnitTestSuite
## The M2 flow without UI: fight, offer, then a second fight with the new power.


func _play(session: GameSession, trace: Array) -> void:
	for step: Variant in trace:
		if step is String and step == "end":
			session.end_turn()
		elif step is String and step == "retreat":
			session.retreat()
		elif step is String and step.begins_with("choose:"):
			session.choose(step.trim_prefix("choose:"))
		else:
			session.act(step)


func test_lure_then_retreat_leads_to_an_offer_with_borrowed_peal() -> void:
	var session := GameSession.new(42)
	_play(session, DevTraces.LURE)
	assert_str(session.state).is_equal(GameSession.STATE_OFFER)
	assert_str(session.last_report["outcome"]).is_equal(Encounter.OUTCOME_RETREAT)
	assert_bool(Traces.offered_ids(session.offer).has("borrowed_peal")).is_true()


func test_choosing_starts_a_trial_fight_with_the_power() -> void:
	var session := GameSession.new(42)
	_play(session, DevTraces.TRIAL_RIBS)
	assert_str(session.state).is_equal(GameSession.STATE_TRIAL)
	assert_bool(session.available_actions().has("shelter_swarm")).is_true()
	assert_str(session.encounter.sheltered_id()).is_equal("moths")


func test_two_opposite_approaches_lead_to_different_powers() -> void:
	var lure := GameSession.new(42)
	_play(lure, DevTraces.LURE)
	var protect := GameSession.new(42)
	_play(protect, DevTraces.PROTECT)
	assert_bool(Traces.offered_ids(lure.offer).has("lantern_ribs")).is_false()
	assert_bool(Traces.offered_ids(protect.offer).has("borrowed_peal")).is_false()
	assert_bool(Traces.offered_ids(protect.offer).has("lantern_ribs")).is_true()


func test_deferring_still_lets_you_fight_again() -> void:
	var session := GameSession.new(42)
	_play(session, DevTraces.LURE)
	session.defer()
	assert_str(session.state).is_equal(GameSession.STATE_TRIAL)
	assert_bool(session.available_actions().has("cast_sound")).is_false()
	assert_bool(session.hero.pending_offer.is_empty()).is_false()


func test_death_ends_the_run() -> void:
	var session := GameSession.new(42)
	session.encounter.hero().body.part("torso").hp = 1
	_play(session, [{"type": "move", "slot": 2}, {"type": "guard", "slot": 3}, "end"])
	assert_str(session.state).is_equal(GameSession.STATE_DONE)
	assert_str(session.last_report["outcome"]).is_equal(Encounter.OUTCOME_DEFEAT)


func test_reset_starts_over() -> void:
	var session := GameSession.new(42)
	_play(session, DevTraces.TRIAL_RIBS)
	session.reset()
	assert_str(session.state).is_equal(GameSession.STATE_FIGHT)
	assert_array(Array(session.hero.evolutions)).is_empty()


func test_main_scene_loads() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	assert_object(scene).is_not_null()
	var node := scene.instantiate()
	add_child(node)
	await get_tree().process_frame
	assert_str((node.get("session") as GameSession).state).is_equal(GameSession.STATE_FIGHT)
	node.queue_free()
