extends GdUnitTestSuite
## Q6 Task 2: weight and containers (Caves of Qud): you carry up to 15 x Strength; over that you
## can't move but can still act; chests hold things, and taking from someone's chest while they
## watch is theft.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(traits: PackedStringArray = []) -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", traits, "coppervein", "breaker")["hero"] as Hero


func _zone(rows: Array, hero: Hero = null) -> Zone:
	var z := Zone.new()
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.hero_data = hero if hero != null else _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	z.plan_all()
	return z


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func test_capacity_is_fifteen_per_strength() -> void:
	var z := _zone(["H...."])
	var strength := int(z.hero_data.attrs["str"])
	assert_int(z.carry_capacity(z.hero())).is_equal(15 * strength)
	assert_int(z.carried_weight(z.hero())).is_equal(0)
	TestKit.hand(z, ["hatchet", "rock"])  # 2 + 1
	assert_int(z.carried_weight(z.hero())).is_equal(3)
	var mule := _zone(["H...."], _hero(PackedStringArray(["pack_mule"])))
	assert_int(mule.carry_capacity(mule.hero())).is_equal(15 * int(mule.hero_data.attrs["str"]) + 15)


func test_overburdened_cannot_move_but_can_drop() -> void:
	var z := _zone(["H...."])
	var load := PackedStringArray()
	while z.carried_weight(z.hero()) <= z.carry_capacity(z.hero()):
		load.append_array(TestKit.hand(z, ["hatchet"]))
	assert_bool(z.overburdened(z.hero())).is_true()
	assert_str(str(z.act({"type": "step", "to": Vector2i(1, 0)})["reason"])).is_equal("overburdened")
	_ok(z, {"type": "wait"})
	_ok(z, {"type": "drop", "item": load[0]})
	assert_that((z.entities[load[0]] as Entity).pos).is_equal(z.hero().pos)
	assert_bool(z.overburdened(z.hero())).is_false()
	_ok(z, {"type": "step", "to": Vector2i(1, 0)})


func test_take_and_put_in_a_chest() -> void:
	var z := _zone(["H.C.."])
	var chest := db.blueprints.spawn("chest", "chest")
	z.add(chest, Vector2i(2, 0))
	z.give(chest, db.blueprints.spawn("rope", "rope"))
	assert_str(str(z.act({"type": "take", "container": "chest", "item": "rope"})["reason"])).is_equal("out_of_reach")
	_ok(z, {"type": "step", "to": Vector2i(1, 0)})
	_ok(z, {"type": "take", "container": "chest", "item": "rope"})
	assert_bool((z.hero().get_part("Inventory") as Inventory).items.has("rope")).is_true()
	assert_bool((chest.get_part("Inventory") as Inventory).items.has("rope")).is_false()
	_ok(z, {"type": "put", "container": "chest", "item": "rope"})
	assert_bool((chest.get_part("Inventory") as Inventory).items.has("rope")).is_true()
	assert_str(str(z.act({"type": "take", "container": "chest", "item": "nothing"})["reason"])).is_equal("not_in_it")


func test_taking_from_an_owned_chest_in_sight_is_theft() -> void:
	var z := _zone([
		"H.C.....",
		"........",
		"....o...",
		"########",
		"....b...",
	])
	var owner := db.blueprints.spawn("islander", "owner")
	z.add(owner, Vector2i(4, 2))
	var away := db.blueprints.spawn("islander", "away")
	z.add(away, Vector2i(4, 4))
	var chest := db.blueprints.spawn("chest", "chest")
	(chest.get_part("ItemContainer") as ItemContainer).owner = "owner"
	z.add(chest, Vector2i(2, 0))
	z.give(chest, db.blueprints.spawn("rope", "rope"))
	z.plan_all()
	var before := int(z.hero_data.reputation.get("islanders", 0))
	_ok(z, {"type": "step", "to": Vector2i(1, 0)})
	_ok(z, {"type": "take", "container": "chest", "item": "rope"})
	var said: Array = (owner.get_part("Brain") as Brain).opinions_about(z.hero_id, z.now)
	assert_int(said.size()).is_equal(1)
	assert_str(str(said[0]["reason"])).contains("took")
	assert_int(int(z.hero_data.reputation.get("islanders", 0))).is_equal(before - Factions.STRIKE_COST)
	assert_bool(Factions.hostile(z, owner, z.hero())).is_false()
	# Behind the wall, nobody saw a thing.
	assert_array((away.get_part("Brain") as Brain).opinions_about(z.hero_id, z.now)).is_empty()
	# Putting it back is no theft, and an unowned chest is free to take from.
	_ok(z, {"type": "put", "container": "chest", "item": "rope"})
	assert_int((owner.get_part("Brain") as Brain).opinions_about(z.hero_id, z.now).size()).is_equal(1)
