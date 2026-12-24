extends GdUnitTestSuite
## Q6 whole-branch review fixes, each pinned by a test that failed first.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(archetype := "breaker") -> Hero:
	var origin := "electrician" if archetype == "artificer" else "butcher"
	return Hero.create(db, "h", "T", origin, "ordinary", PackedStringArray(), "coppervein", archetype)["hero"] as Hero


func _ok(result: Dictionary, what: String) -> void:
	assert_bool(bool(result["ok"])).override_failure_message("%s: %s" % [what, str(result.get("reason", ""))]).is_true()


func _carried(z: Zone, blueprint: String) -> String:
	for item_id in (z.hero().get_part("Inventory") as Inventory).items:
		if (z.entities[item_id] as Entity).blueprint == blueprint:
			return item_id
	return ""


## A torch you carry burns once for the time that passes, however many zones you cross.
func test_carried_torch_burns_once_across_zones() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 12 * 60)
	var torch := _carried(w.active, "torch")
	_ok(w.active.act({"type": "light", "item": torch}), "light")
	var flame := (w.active.entities[torch] as Entity).get_part("LightSource") as LightSource
	var lit_at := w.active.turn()
	w.active.hero().pos = Vector2i(0, 1)
	w.active.plan_all()
	_ok(w.act({"type": "step", "to": Vector2i(-1, 1)}), "walk west")
	for i in 40:
		_ok(w.act({"type": "wait"}), "wait")
	w.active.hero().pos = w.active.place_near(w.active.hero(), Vector2i(w.active.grid.width - 1, w.active.hero().pos.y))
	w.active.plan_all()
	_ok(w.act({"type": "step", "to": Vector2i(w.active.grid.width, w.active.hero().pos.y)}), "walk back east")
	assert_str(w.active.id).is_equal("church_bay")
	_ok(w.act({"type": "wait"}), "wait")
	var passed := w.active.turn() - lit_at
	assert_int(flame.turns_left).is_greater_equal(LightSource.BURN_TURNS - passed - 1)


## Too much to carry stops you leaving a zone too: on foot, by boat or on the map.
func test_overburdened_cannot_leave_a_zone() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 12 * 60)
	var z := w.active
	while not z.overburdened(z.hero()):
		TestKit.hand(z, ["chest"])
	z.hero().pos = Vector2i(0, 1)
	z.plan_all()
	assert_str(str(w.act({"type": "step", "to": Vector2i(-1, 1)})["reason"])).is_equal("overburdened")
	assert_str(w.active.id).is_equal("church_bay")
	var harbour := World.new_game(_hero(), db, Zones.START_ZONE, 12 * 60)
	var hz := harbour.active
	while not hz.overburdened(hz.hero()):
		TestKit.hand(hz, ["chest"])
	var boat: Entity = hz.entities["currach"]
	hz.hero().pos = hz.place_near(hz.hero(), boat.pos)
	hz.plan_all()
	assert_str(str(harbour.act({"type": "row", "boat": "currach"})["reason"])).is_equal("overburdened")
	w.hero_data.visited.append("brockley")
	assert_str(str(w.travel("brockley")["reason"])).is_equal("overburdened")


## A Q5 save gains the things Q6 placed in zones it had already visited.
func test_q5_save_gains_q6_places() -> void:
	var loaded := SaveStore.load_world("res://test/fixtures/q5_save", db)
	var w: World = loaded["world"]
	assert_bool(w.active.entities.has("boathouse_chest")).is_true()
	assert_bool(((w.active.entities["boathouse_chest"] as Entity).get_part("Inventory") as Inventory).items.size() > 0).is_true()
	# Saved again and loaded, nothing is added twice.
	var dir := "user://q5_upgrade_save"
	assert_int(SaveStore.save_world(dir, w.hero_data, loaded["rng"], w)).is_equal(OK)
	var again: World = SaveStore.load_world(dir, db)["world"]
	var chests := 0
	for e: Entity in again.active.entities.values():
		if e.blueprint == "chest":
			chests += 1
	assert_int(chests).is_equal(1)
	# A zone saved before Q6 gets its new tide pools where the ground is still clear.
	var light := Zones.build_zone("east_light", db)
	var old := light.to_dict()
	old.erase("built_for")
	var rows: Array = old["rows"]
	rows[12] = str(rows[12]).replace("~", ".")
	var z := Zone.from_dict(old, db)
	Zones.upgrade(z, db)
	assert_str(z.grid.terrain(Vector2i(19, 12))).is_equal(TileGrid.WATER)


## A stack keeps one pouch: putting it in a chest and taking it back merges it with what you have.
func test_stacks_merge_through_a_chest() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 12 * 60)
	var z := w.active
	var chest: Entity = z.entities["boathouse_chest"]
	(chest.get_part("ItemContainer") as ItemContainer).owner = ""
	z.hero().pos = z.place_near(z.hero(), chest.pos)
	z.plan_all()
	var start := Trade.aetherium(z, z.hero())
	var pouch := _carried(z, "aetherium")
	_ok(z.act({"type": "put", "container": chest.id, "item": pouch}), "put the pouch in")
	Trade.add_aetherium(z, z.hero(), 5)
	_ok(z.act({"type": "take", "container": chest.id, "item": pouch}), "take it back")
	assert_int(Trade.aetherium(z, z.hero())).is_equal(start + 5)


## Things you make carry the zone in their ids, so two zones never hand out the same one.
func test_made_items_have_ids_unique_across_zones() -> void:
	var a := World.new_game(_hero("artificer"), db, "church_bay", 12 * 60).active
	var b := World.new_game(_hero("artificer"), db, "brockley", 12 * 60).active
	for z: Zone in [a, b]:
		TestKit.hand(z, ["cloth", "timber"])
		while z.entities.size() < 40:
			z.entities["pad_%d" % z.entities.size()] = Entity.new()
		_ok(z.act({"type": "craft", "recipe": "torch"}), "make a torch")
	var made := PackedStringArray()
	for z: Zone in [a, b]:
		for item_id in (z.hero().get_part("Inventory") as Inventory).items:
			if item_id.contains("_made_"):
				made.append(item_id)
	assert_int(made.size()).is_equal(2)
	assert_str(made[0]).is_not_equal(made[1])


## Coats explain themselves on hover.
func test_coats_are_described() -> void:
	var fx := PartRegistry.create("Effects") as Effects
	fx.add({"kind": "wet", "turns": 6, "liquid": "water"})
	fx.add({"kind": "oily", "turns": 3, "liquid": "lamp_oil"})
	var words := "\n".join(fx.describe())
	assert_str(words).contains("Wet (6 turns): takes half heat; carries lightning.")
	assert_str(words).contains("Oily (3 turns): takes half again as much heat.")


## Water poured on burning oil puts it out.
func test_water_poured_on_fire_puts_it_out() -> void:
	var z := World.new_game(_hero(), db, "church_bay", 12 * 60).active
	var p := z.hero().pos + Vector2i(1, 0)
	if not z.grid.can_step(z.hero().pos, p):
		p = z.hero().pos + Vector2i(-1, 0)
	Liquids.pour(z, p, "lamp_oil", 30)
	Fire.apply(z, p, Fire.TORCH_HEAT, "")
	assert_bool(Fire.burning(z, p)).is_true()
	Liquids.pour(z, p, "water", 30)
	assert_bool(Fire.burning(z, p)).is_false()
