extends GdUnitTestSuite
## Q5 Task 10: character creation in Caves of Qud's order: origin, archetype (by aspects),
## body and bloodline and traits, point-buy attributes, a name, a summary.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _option(draft: CreationDraft, step: String, id: String) -> Dictionary:
	for o: Dictionary in draft.options(step):
		if str(o["id"]) == id:
			return o
	return {}


func test_draft_walks_qud_steps_and_builds_the_hero() -> void:
	var draft := CreationDraft.new(db)
	assert_array(Array(CreationDraft.STEPS)).contains_exactly(["origin", "archetype", "body", "attributes", "name", "summary"])
	assert_bool(_option(draft, "origin", "paramedic").is_empty()).is_false()
	assert_bool(draft.choose("origin", "paramedic")).is_true()
	# Archetypes open by aspect: a Paramedic (wild, learned, martial) has no craft.
	assert_bool(_option(draft, "archetype", "wildcaller")["enabled"]).is_true()
	var artificer := _option(draft, "archetype", "artificer")
	assert_bool(artificer["enabled"]).is_false()
	assert_str(str(artificer["why"])).is_equal("Needs the craft aspect; a Paramedic has wild, learned and martial.")
	assert_bool(draft.choose("archetype", "artificer")).is_false()
	assert_bool(draft.choose("archetype", "wildcaller")).is_true()
	# Body, bloodline and traits share the body step; traits spend the trait budget.
	assert_bool(draft.choose("body", "ordinary")).is_true()
	assert_bool(draft.choose("body", "afterimage")).is_true()
	assert_bool(draft.choose("body", "night_eyed")).is_true()  # 2 points of 4
	assert_bool(draft.choose("body", "quick_hands")).is_true()  # 4 of 4
	assert_bool(draft.choose("body", "thick_skin")).is_false()  # over budget
	assert_str(str(_option(draft, "body", "thick_skin")["why"])).is_equal("Costs 1 trait point; you have 0 left.")
	assert_bool(draft.choose("body", "frail")).is_true()  # a bad trait gives a point back
	assert_bool(draft.choose("body", "thick_skin")).is_true()
	assert_bool(draft.choose("body", "frail")).is_true()  # choosing again takes it off...
	assert_bool(draft.traits.has("frail")).is_false()
	assert_str(draft.problem()).is_equal("over_budget")  # ...which leaves thick skin over budget
	assert_bool(draft.choose("body", "thick_skin")).is_true()
	assert_int(draft.trait_points_left()).is_equal(0)
	assert_str(draft.problem()).is_equal("no_name")  # the only thing left
	# Attributes: 5 points; each attribute from 2 to 8.
	assert_int(draft.points_left()).is_equal(5)
	for i in 3:
		assert_bool(draft.raise("eth")).is_true()
	assert_bool(draft.lower("str")).is_true()
	assert_bool(draft.lower("str")).is_true()
	assert_bool(draft.lower("str")).is_false()  # Strength 2 is the floor
	assert_int(draft.points_left()).is_equal(4)
	for i in 4:
		assert_bool(draft.raise("dex")).is_true()
	assert_bool(draft.raise("dex")).is_false()  # no points left (and 8 is the ceiling)
	assert_int(draft.value("dex")).is_equal(8)
	draft.name = "Aoife"
	var summary := "\n".join(draft.summary())
	assert_str(summary).contains("Aoife, Paramedic, Wildcaller")
	assert_str(summary).contains("Ethera 7")
	assert_str(summary).contains("Trade presence 7: you pay value / 0.48")
	assert_str(summary).contains("Notice hidden things at 15 (Dexterity + Ethera)")
	var made := draft.build()
	assert_bool(made["ok"]).override_failure_message(str(made["error"])).is_true()
	var hero: Hero = made["hero"]
	assert_str(hero.display_name).is_equal("Aoife")
	assert_int(int(hero.attrs["str"])).is_equal(2)
	assert_int(int(hero.attrs["eth"])).is_equal(7)
	assert_int(int(hero.attrs["dex"])).is_equal(8)
	assert_str(hero.bloodline_id).is_equal("afterimage")
	assert_int(hero.unspent).is_equal(0)


func test_point_buy_limits_in_the_rules() -> void:
	var ok := Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker", {"str": -2, "dex": 4, "con": 3})
	assert_bool(ok["ok"]).override_failure_message(str(ok["error"])).is_true()
	assert_int(int((ok["hero"] as Hero).attrs["str"])).is_equal(2)
	var too_low := Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker", {"str": -3, "dex": 4})
	assert_str(str(too_low["error"])).is_equal("bad_attribute")
	var too_high := Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker", {"dex": 5})
	assert_str(str(too_high["error"])).is_equal("bad_attribute")
	var draft := CreationDraft.new(db)
	assert_str(draft.problem()).is_equal("no_origin")
	draft.choose("origin", "butcher")
	assert_str(draft.problem()).is_equal("no_archetype")
	draft.choose("archetype", "breaker")
	assert_str(draft.problem()).is_equal("no_name")
	draft.name = "  "
	assert_str(draft.problem()).is_equal("no_name")
	draft.name = "Rua"
	assert_str(draft.problem()).is_equal("")  # body and bloodline default to ordinary and coppervein
