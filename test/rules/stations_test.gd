extends GdUnitTestSuite
## Q7 Task 3: buildings unlock recipes (Loop Hero). Beside a workbench anyone can make arrows and a
## spear; beside a forge anyone can make a blade sharp without a whetstone; a pick needs a forge
## that stands beside a workbench, so the layout decides it.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hub() -> Zone:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN
	z.id = "test_hub"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(["............", "............", "............", "............", "............", "............", "H..........."]))
	z.hero_data = Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"]
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	var heart := db.blueprints.spawn("heart_stone", "heart")
	z.add(heart, Vector2i(10, 0))
	(heart.get_part("Sanctuary") as Sanctuary).claimed_by = z.hero_id
	z.plan_all()
	return z


func _put(z: Zone, kind: String, at: Vector2i) -> Entity:
	var def: BuildingDef = db.buildings[kind]
	var e := db.blueprints.spawn(def.blueprint, "test_%s_%d" % [kind, z.entities.size()])
	(e.get_part("Building") as Building).kind = kind
	(e.get_part("Building") as Building).owner = z.hero_id
	z.add(e, at)
	return e


func _stand(z: Zone, p: Vector2i) -> void:
	z.hero().pos = p
	z.plan_all()


func test_arrows_and_a_spear_beside_a_workbench() -> void:
	var z := _hub()
	TestKit.hand(z, ["timber", "scrap_iron", "timber", "scrap_iron"])
	_stand(z, Vector2i(0, 6))
	assert_str(str(z.act({"type": "craft", "recipe": "arrows"})["reason"])).is_equal("needs_workbench")
	_put(z, "workbench", Vector2i(1, 5))
	assert_bool(Crafting.can_use(z, z.hero(), "arrows")).is_true()
	assert_bool(z.act({"type": "craft", "recipe": "arrows"})["ok"]).is_true()
	assert_int(Crafting.count(z, z.hero(), "arrow")).is_equal(6)
	assert_bool(z.act({"type": "craft", "recipe": "spear"})["ok"]).is_true()
	assert_int(Crafting.count(z, z.hero(), "spear")).is_equal(1)


func test_a_pick_needs_a_forge_beside_a_workbench() -> void:
	var z := _hub()
	TestKit.hand(z, ["scrap_iron", "scrap_iron", "timber"])
	_stand(z, Vector2i(0, 6))
	_put(z, "forge", Vector2i(1, 6))
	assert_str(str(z.act({"type": "craft", "recipe": "pick"})["reason"])).is_equal("needs_forge_beside_workbench")
	_put(z, "workbench", Vector2i(3, 6))
	assert_str(str(z.act({"type": "craft", "recipe": "pick"})["reason"])).is_equal("needs_forge_beside_workbench")
	_put(z, "workbench", Vector2i(2, 5))
	assert_bool(z.act({"type": "craft", "recipe": "pick"})["ok"]).is_true()
	assert_int(Crafting.count(z, z.hero(), "pick")).is_equal(1)


func test_a_forge_sharpens_without_a_whetstone() -> void:
	var z := _hub()
	var knife := TestKit.hand(z, ["knife", "scrap_iron"])[0]
	_stand(z, Vector2i(0, 6))
	assert_str(Crafting.mod_refusal(z, z.hero(), "sharp", knife)).is_equal("unknown_recipe")
	_put(z, "forge", Vector2i(0, 5))
	assert_str(Crafting.mod_refusal(z, z.hero(), "sharp", knife)).is_equal("")
	assert_bool(z.act({"type": "mod", "mod": "sharp", "item": knife})["ok"]).is_true()
