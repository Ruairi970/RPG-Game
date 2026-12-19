extends GdUnitTestSuite
## M1 gate: the spec's worked example. Lure alone -> Borrowed Peal, protection
## alone -> Lantern Ribs, both in one fight -> Hush Orchard, neither -> none of the three.

const EARNED := ["borrowed_peal", "lantern_ribs", "hush_orchard"]

var db: ContentDB
var engine: OfferEngine


func before_test() -> void:
	db = ContentDB.load_default()
	engine = OfferEngine.new(db)


func _offer_for(traces: Array) -> Dictionary:
	var hero := Traces.hero_after(traces)
	return hero.open_offer(engine, RngStreams.new(42).stream("offer"))


func test_content_is_valid() -> void:
	assert_array(Array(db.errors)).is_empty()
	assert_int(db.evolutions.size()).is_equal(6)


func test_lure_alone_offers_borrowed_peal() -> void:
	var ids := Traces.offered_ids(_offer_for([Traces.LURE]))
	assert_bool(ids.has("borrowed_peal")).is_true()
	assert_bool(ids.has("lantern_ribs")).is_false()
	assert_bool(ids.has("hush_orchard")).is_false()
	assert_int(ids.size()).is_equal(3)


func test_protection_alone_offers_lantern_ribs() -> void:
	var ids := Traces.offered_ids(_offer_for([Traces.PROTECT]))
	assert_bool(ids.has("lantern_ribs")).is_true()
	assert_bool(ids.has("borrowed_peal")).is_false()
	assert_bool(ids.has("hush_orchard")).is_false()


func test_both_in_one_fight_offers_hush_orchard_first() -> void:
	var ids := Traces.offered_ids(_offer_for([Traces.BOTH]))
	assert_str(ids[0]).is_equal("hush_orchard")
	assert_bool(ids.has("borrowed_peal")).is_true()
	assert_bool(ids.has("lantern_ribs")).is_true()


func test_both_in_separate_fights_does_not_offer_the_hybrid() -> void:
	var ids := Traces.offered_ids(_offer_for([Traces.LURE, Traces.PROTECT]))
	assert_bool(ids.has("hush_orchard")).is_false()
	assert_bool(ids.has("borrowed_peal")).is_true()
	assert_bool(ids.has("lantern_ribs")).is_true()
	assert_int(ids.size()).is_equal(3)  # the third place is a pivot


func test_neither_offers_none_of_the_three() -> void:
	var ids := Traces.offered_ids(_offer_for([Traces.NEITHER]))
	for evo_id: String in EARNED:
		assert_bool(ids.has(evo_id)).is_false()
	assert_int(ids.size()).is_equal(3)


func test_offer_explains_with_concrete_deeds() -> void:
	var offer := _offer_for([Traces.LURE])
	for choice: Dictionary in offer["choices"]:
		if choice["evolution_id"] == "borrowed_peal":
			assert_array(choice["reasons"]).is_not_empty()
			assert_str(choice["explanation"]).is_equal("You taught bronze to answer itself.")
			assert_str(choice["cost"]).is_not_empty()
	assert_str(str(offer["debug"]["lantern_ribs"])).starts_with("rejected")


func test_chosen_power_adds_a_new_action() -> void:
	var hero := Traces.hero_after([Traces.LURE])
	var offer := hero.open_offer(engine, RngStreams.new(42).stream("offer"))
	assert_bool(hero.available_actions(db).has("cast_sound")).is_false()
	assert_bool(hero.accept(offer["id"], "borrowed_peal")).is_true()
	assert_bool(hero.available_actions(db).has("cast_sound")).is_true()


func test_owning_a_branch_excludes_the_hybrid_later() -> void:
	var hero := Traces.hero_after([Traces.LURE])
	var offer := hero.open_offer(engine, RngStreams.new(42).stream("offer"))
	hero.accept(offer["id"], "borrowed_peal")
	var enc := Traces.run(Traces.BOTH, "enc_late")
	hero.evidence.absorb(enc.deeds, false, 0)
	var next := hero.open_offer(engine, RngStreams.new(42).stream("offer"))
	var ids := Traces.offered_ids(next)
	assert_bool(ids.has("hush_orchard")).is_false()
	assert_bool(ids.has("lantern_ribs")).is_true()  # a late change of strategy still opens a path
