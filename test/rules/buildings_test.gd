extends GdUnitTestSuite
## Q7: buildings to scale (Ruairi 2026-12-24: "more complex and to scale than just requiring one
## tile"). Each kind has a footprint of timber walls, a doorway, floor and furniture, and can be
## turned. Only where you claimed a heart; every tile must be open; you stand beside it, outside it;
## the glow rule holds for every tile; paid from your pack and then your own stockpiles.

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
		"..............",
		"..............",
		"..............",
		"..............",
		"..............",
		"..............",
		"H.............",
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


func _cost(kind: String) -> Array:
	var out: Array = []
	var def: BuildingDef = db.buildings[kind]
	for bp: String in def.cost:
		for i in int(def.cost[bp]):
			out.append(bp)
	return out


func _build(z: Zone, kind: String, at: Vector2i, turn := 0) -> Dictionary:
	TestKit.hand(z, _cost(kind))
	return z.act({"type": "build", "building": kind, "to": at, "turn": turn})


func test_building_kinds_load_and_validate() -> void:
	for kind: String in ["shelter", "stockpile", "workbench", "forge", "infirmary"]:
		var def: BuildingDef = db.buildings[kind]
		assert_int(def.footprint.size()).is_greater(1 if kind != "stockpile" else 0)
		assert_int("".join(def.footprint).count(def.core)).is_equal(1)
		for ch: String in def.pieces:
			assert_bool(db.blueprints.defs.has(str(def.pieces[ch]))).is_true()


func test_a_shelter_stands_to_scale() -> void:
	var z := _hub()
	_stand(z, Vector2i(0, 4))
	assert_bool(_build(z, "shelter", Vector2i(1, 0))["ok"]).is_true()
	var walls := 0
	for y in 4:
		for x in range(1, 5):
			if z.grid.terrain(Vector2i(x, y)) == TileGrid.TIMBER_WALL:
				walls += 1
	assert_int(walls).is_equal(11)
	assert_str(z.grid.terrain(Vector2i(3, 3))).is_equal(TileGrid.DOORWAY)
	var core := Buildings.at(z, Vector2i(1, 0))
	assert_object(core).is_not_null()
	assert_object(core.pos).is_equal(Vector2i(2, 1))
	assert_object(Buildings.at(z, Vector2i(3, 1))).is_equal(core)
	assert_bool(z.grid.blocks_move(Vector2i(1, 0)) and z.grid.blocks_sight(Vector2i(1, 0))).is_true()
	assert_bool(z.grid.blocks_move(Vector2i(3, 3))).is_false()
	assert_bool(z.grid.blocks_move(Vector2i(2, 1))).is_false()  # you can walk in and lie on a bunk
	assert_int(Crafting.count(z, z.hero(), "timber")).is_equal(0)


func test_every_tile_must_be_open() -> void:
	var z := _hub()
	_stand(z, Vector2i(0, 4))
	var islander := db.blueprints.spawn("islander", "test_islander")
	z.add(islander, Vector2i(2, 2))
	assert_str(str(_build(z, "shelter", Vector2i(1, 0))["reason"])).is_equal("occupied")
	_stand(z, Vector2i(4, 5))
	assert_str(str(_build(z, "shelter", Vector2i(5, 1))["reason"])).is_equal("occupied")  # the heart
	_stand(z, Vector2i(10, 2))
	assert_str(str(_build(z, "shelter", Vector2i(11, 3))["reason"])).is_equal("occupied")  # off the edge


func test_you_stand_beside_it_not_inside_it() -> void:
	var z := _hub()
	_stand(z, Vector2i(2, 2))
	assert_str(str(_build(z, "shelter", Vector2i(1, 0))["reason"])).is_equal("in_the_way")
	_stand(z, Vector2i(0, 6))
	assert_str(str(_build(z, "shelter", Vector2i(1, 0))["reason"])).is_equal("out_of_reach")


func test_the_glow_rule_holds_for_every_tile() -> void:
	var z := _hub()
	_stand(z, Vector2i(5, 5))
	var v := Buildings.preview(z, z.hero(), "infirmary", Vector2i(1, 2))
	assert_str(str(v["reason"])).is_equal("needs_glow")
	_stand(z, Vector2i(2, 2))
	assert_str(str(Buildings.preview(z, z.hero(), "forge", Vector2i(1, 0))["reason"])).is_equal("not_in_glow")
	_stand(z, Vector2i(2, 5))
	assert_bool(_build(z, "infirmary", Vector2i(3, 4))["ok"]).is_true()


func test_turning_turns_the_footprint() -> void:
	var z := _hub()
	_stand(z, Vector2i(0, 4))
	var v := Buildings.preview(z, z.hero(), "shelter", Vector2i(1, 0), 1)
	assert_int((v["tiles"] as Array).size()).is_equal(16)
	assert_bool(_build(z, "shelter", Vector2i(1, 0), 1)["ok"]).is_true()
	assert_str(z.grid.terrain(Vector2i(1, 2))).is_equal(TileGrid.DOORWAY)


func test_costs_come_from_your_pack_then_your_stockpile() -> void:
	var z := _hub()
	_stand(z, Vector2i(0, 4))
	assert_bool(_build(z, "stockpile", Vector2i(0, 2))["ok"]).is_true()
	var pile := Buildings.at(z, Vector2i(0, 2))
	for i in 4:
		z.give(pile, db.blueprints.spawn("timber", "test_pile_timber_%d" % i))
	TestKit.hand(z, ["timber", "timber", "cloth", "cloth"])
	_stand(z, Vector2i(1, 4))
	assert_bool(z.act({"type": "build", "building": "shelter", "to": Vector2i(2, 0)})["ok"]).is_true()
	assert_int(Crafting.count(z, z.hero(), "timber")).is_equal(0)
	assert_int(Crafting.count(z, pile, "timber")).is_equal(0)
	assert_int(Crafting.count(z, z.hero(), "cloth")).is_equal(0)


func test_a_stack_split_between_pack_and_stockpile_pays() -> void:
	var z := _hub()
	_stand(z, Vector2i(0, 4))
	assert_bool(_build(z, "stockpile", Vector2i(0, 2))["ok"]).is_true()
	var pile := Buildings.at(z, Vector2i(0, 2))
	for i in 3:
		z.give(pile, db.blueprints.spawn("timber", "test_pile_timber_%d" % i))
	TestKit.hand(z, ["timber", "timber"])
	_stand(z, Vector2i(1, 5))
	assert_bool(z.act({"type": "build", "building": "stockpile", "to": Vector2i(2, 3)})["ok"]).is_true()
	assert_int(Crafting.count(z, pile, "timber")).is_equal(2)


func test_taking_it_down_gives_back_the_ground_and_half() -> void:
	var z := _hub()
	_stand(z, Vector2i(0, 4))
	assert_bool(_build(z, "shelter", Vector2i(1, 0))["ok"]).is_true()
	z.grid.set_terrain(Vector2i(1, 1), TileGrid.RUBBLE)  # one wall was broken
	var core := Buildings.at(z, Vector2i(1, 0))
	var bunks := (core.get_part("Building") as Building).pieces.duplicate()
	assert_str(Buildings.take_down(z, z.hero(), core.id)).is_equal("")
	for y in 4:
		for x in range(1, 5):
			assert_str(z.grid.terrain(Vector2i(x, y))).is_equal(TileGrid.FLOOR)
	for piece_id in bunks:
		assert_bool(z.entities.has(piece_id)).is_false()
	assert_int(Crafting.count(z, z.hero(), "timber")).is_equal(3)
	assert_int(Crafting.count(z, z.hero(), "cloth")).is_equal(1)


func test_buildings_survive_save_and_load() -> void:
	var z := _hub()
	_stand(z, Vector2i(0, 4))
	assert_bool(_build(z, "shelter", Vector2i(1, 0), 2)["ok"]).is_true()
	var back := Zone.from_dict(JSON.parse_string(JSON.stringify(z.to_dict())), db)
	var core := Buildings.at(back, Vector2i(1, 0))
	assert_object(core).is_not_null()
	assert_str((core.get_part("Building") as Building).kind).is_equal("shelter")
	assert_str(back.grid.terrain(Vector2i(1, 0))).is_equal(TileGrid.TIMBER_WALL)
	assert_str(JSON.stringify(back.to_dict())).is_equal(JSON.stringify(z.to_dict()))
