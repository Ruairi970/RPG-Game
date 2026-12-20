extends GdUnitTestSuite
## The creator, bloodlines and skills by use: the layers kept from M4 after the side-view
## build was removed (2026-12-20).

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(origin: String, body_kind: String, bloodline: String, traits: PackedStringArray = []) -> Hero:
	var made := Hero.create(db, "h", "Test", origin, body_kind, traits, bloodline, "", {"str": 0})
	assert_bool(made["ok"]).is_true()
	return made["hero"]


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


func test_bloodline_awakens_the_way_you_act() -> void:
	var lurer := _hero("butcher", "ordinary", "coppervein")
	lurer.note("lured", "east_light:seal_bull", {"site": "east_light"})
	lurer.line_points = Hero.LINE_THRESHOLD
	assert_str(lurer.check_awakening(db)).is_equal("false_pulse")
	var guard := _hero("butcher", "ordinary", "coppervein")
	guard.note("ally_protected", "east_light:niamh", {"site": "east_light"})
	guard.line_points = Hero.LINE_THRESHOLD - 1
	assert_str(guard.check_awakening(db)).is_empty()  # not yet over the threshold
	guard.line_points += 1
	assert_str(guard.check_awakening(db)).is_equal("earthed")


func test_skills_grow_by_use_and_unlock_techniques() -> void:
	var hero := _hero("butcher", "ordinary", "moultkin")
	assert_int(hero.skill_rank("melee")).is_equal(1)
	assert_bool(hero.effects(db).has("long_reach")).is_false()
	assert_array(Array(hero.add_skill_uses({"melee": 5}))).is_equal(["melee"])
	assert_bool(hero.effects(db).has("long_reach")).is_true()


func test_retired_save_fields_are_ignored() -> void:
	var data := _hero("paramedic", "ordinary", "afterimage").to_dict()
	data["evolutions"] = ["hush_orchard"]
	data["evidence"] = {"lured_strike:bell": 1}
	data["pending_offer"] = {"id": "x"}
	var restored := Hero.from_dict(data)
	assert_str(restored.origin_id).is_equal("paramedic")
	assert_bool(restored.to_dict().has("evolutions")).is_false()
