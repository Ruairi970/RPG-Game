extends GdUnitTestSuite
## Q7 Task 1: building on a tile (Cataclysm's construction on a Loop Hero camp). Only where you
## claimed a heart, one building to a tile, paid from your pack and then your own stockpiles.
## Placement rules come from each building kind's properties: the heart's glow, and what must not
## stand in it.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


## A 12 x 7 field with the heart at (6, 3), claimed by the hero unless `claimed` is false.
func _hub(claimed := true) -> Zone:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN
	z.id = "test_hub"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray([
		"............",
		"............",
		"............",
		"............",
		"............",
		"............",
		"H...........",
	]))
	z.hero_data = _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	var heart := db.blueprints.spawn("heart_stone", "heart")
	z.add(heart, Vector2i(6, 3))
	if claimed:
		(heart.get_part("Sanctuary") as Sanctuary).claimed_by = z.hero_id
	z.plan_all()
	return z


func _stand(z: Zone, p: Vector2i) -> void:
	z.hero().pos = p
	z.plan_all()


func test_building_kinds_load_and_validate() -> void:
	assert_array(db.errors).is_empty()
	for id in ["shelter", "stockpile", "workbench", "forge", "infirmary"]:
		assert_bool(db.buildings.has(id)).override_failure_message("no building " + id).is_true()
	var shelter: BuildingDef = db.buildings["shelter"]
	assert_int(shelter.beds).is_equal(2)
	assert_dict(shelter.cost).is_equal({"timber": 3, "cloth": 1})


func test_build_a_shelter_beside_you() -> void:
	var z := _hub()
	_stand(z, Vector2i(1, 1))
	TestKit.hand(z, ["timber", "timber", "timber", "cloth", "cloth"])
	var preview := Buildings.preview(z, z.hero(), "shelter", Vector2i(2, 1))
	assert_bool(preview["ok"]).is_true()
	assert_str(str(preview["unlocks"])).contains("2 beds")
	var t0 := z.now
	var result := z.act({"type": "build", "building": "shelter", "to": Vector2i(2, 1)})
	assert_bool(result["ok"]).override_failure_message(str(result)).is_true()
	assert_int(z.now - t0).is_greater_equal(BuildingDef.new().build_turns)
	var built := Buildings.at(z, Vector2i(2, 1))
	assert_object(built).is_not_null()
	assert_str((built.get_part("Building") as Building).kind).is_equal("shelter")
	assert_str(z.blocker(Vector2i(2, 1))).is_equal(built.id)
	assert_int(Crafting.count(z, z.hero(), "timber")).is_equal(0)
	assert_int(Crafting.count(z, z.hero(), "cloth")).is_equal(1)
	assert_int(z.deeds.of_type("built").size()).is_equal(1)


func test_building_refusals_say_why() -> void:
	var z := _hub()
	_stand(z, Vector2i(1, 1))
	assert_str(Buildings.preview(z, z.hero(), "shelter", Vector2i(2, 1))["reason"]).is_equal("lacks_materials")
	assert_dict(Buildings.preview(z, z.hero(), "shelter", Vector2i(2, 1))["missing"]).is_equal({"timber": 3, "cloth": 1})
	TestKit.hand(z, ["timber", "timber", "cloth", "cloth", "timber"])
	assert_str(Buildings.preview(z, z.hero(), "shelter", Vector2i(4, 4))["reason"]).is_equal("out_of_reach")
	assert_str(Buildings.preview(z, z.hero(), "shelter", Vector2i(1, 1))["reason"]).is_equal("occupied")
	assert_str(Buildings.preview(z, z.hero(), "nothing_like_it", Vector2i(2, 1))["reason"]).is_equal("no_such_building")
	# The infirmary must stand in the glow; the forge must not.
	assert_str(Buildings.preview(z, z.hero(), "infirmary", Vector2i(2, 1))["reason"]).is_equal("needs_glow")
	_stand(z, Vector2i(5, 3))
	TestKit.hand(z, ["scrap_iron", "scrap_iron", "leather"])
	assert_str(Buildings.preview(z, z.hero(), "forge", Vector2i(5, 2))["reason"]).is_equal("not_in_glow")
	assert_str(Buildings.preview(z, z.hero(), "shelter", Vector2i(6, 3))["reason"]).is_equal("occupied")
	var elsewhere := _hub(false)
	TestKit.hand(elsewhere, ["timber", "timber", "timber", "cloth"])
	_stand(elsewhere, Vector2i(1, 1))
	assert_str(Buildings.preview(elsewhere, elsewhere.hero(), "shelter", Vector2i(2, 1))["reason"]).is_equal("not_your_place")
	assert_bool(elsewhere.act({"type": "build", "building": "shelter", "to": Vector2i(2, 1)})["ok"]).is_false()


func test_the_glow_is_three_steps_round_the_heart() -> void:
	var z := _hub()
	assert_bool(Buildings.in_glow(z, Vector2i(3, 3))).is_true()
	assert_bool(Buildings.in_glow(z, Vector2i(9, 6))).is_true()
	assert_bool(Buildings.in_glow(z, Vector2i(2, 3))).is_false()
	var outside := _hub(false)
	assert_bool(Buildings.in_glow(outside, Vector2i(5, 3))).is_false()


func test_costs_come_from_your_pack_then_your_stockpile() -> void:
	var z := _hub()
	_stand(z, Vector2i(1, 1))
	TestKit.hand(z, ["timber", "timber"])
	assert_bool(z.act({"type": "build", "building": "stockpile", "to": Vector2i(0, 0)})["ok"]).is_true()
	var pile := Buildings.at(z, Vector2i(0, 0))
	assert_object(pile.get_part("ItemContainer")).is_not_null()
	assert_str((pile.get_part("ItemContainer") as ItemContainer).owner).is_equal(z.hero_id)
	# Two timber and the cloth in the stockpile, one timber in the pack: a shelter takes all four.
	for bp in ["timber", "timber", "cloth"]:
		z.give(pile, db.blueprints.spawn(bp, "pile_%s_%d" % [bp, z.entities.size()]))
	TestKit.hand(z, ["timber"])
	assert_bool(z.act({"type": "build", "building": "shelter", "to": Vector2i(2, 1)})["ok"]).is_true()
	assert_int(Crafting.count(z, pile, "timber")).is_equal(0)
	assert_int(Crafting.count(z, pile, "cloth")).is_equal(0)
	assert_int(Crafting.count(z, z.hero(), "timber")).is_equal(0)


func test_taking_a_building_down_gives_back_half() -> void:
	var z := _hub()
	_stand(z, Vector2i(1, 1))
	TestKit.hand(z, ["timber", "timber", "timber", "cloth"])
	assert_bool(z.act({"type": "build", "building": "shelter", "to": Vector2i(2, 1)})["ok"]).is_true()
	var shelter := Buildings.at(z, Vector2i(2, 1))
	assert_bool(z.act({"type": "take_down", "target": shelter.id})["ok"]).is_true()
	assert_object(Buildings.at(z, Vector2i(2, 1))).is_null()
	assert_int(Crafting.count(z, z.hero(), "timber")).is_equal(1)
	assert_int(Crafting.count(z, z.hero(), "cloth")).is_equal(0)


func test_buildings_survive_save_and_load() -> void:
	var z := _hub()
	_stand(z, Vector2i(1, 1))
	TestKit.hand(z, ["timber", "timber", "timber", "cloth"])
	assert_bool(z.act({"type": "build", "building": "shelter", "to": Vector2i(2, 1)})["ok"]).is_true()
	var back := Zone.from_dict(JSON.parse_string(JSON.stringify(z.to_dict())), db)
	var shelter := Buildings.at(back, Vector2i(2, 1))
	assert_object(shelter).is_not_null()
	assert_str((shelter.get_part("Building") as Building).kind).is_equal("shelter")
	assert_str(JSON.stringify(back.to_dict())).is_equal(JSON.stringify(z.to_dict()))
