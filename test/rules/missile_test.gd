extends GdUnitTestSuite
## Bones 3, Task 3: missile weapons (Caves of Qud): an exact line, the first creature or wall
## in it is hit, shown before you loose; penetration as in melee; reloading costs a move.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func _zone(rows: Array) -> Zone:
	var z := Zone.new()
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.hero_data = _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	z.plan_all()
	return z


func _add(z: Zone, blueprint: String, eid: String, at: Vector2i) -> Entity:
	var e := db.blueprints.spawn(blueprint, eid)
	z.add(e, at)
	z.plan_all()
	return e


func _sling(z: Zone, stones: int) -> void:
	z.give(z.hero(), db.blueprints.spawn("sling", "sling"))
	for i in stones:
		z.give(z.hero(), db.blueprints.spawn("sling_stone", "stone_%d" % i))
	_ok(z, {"type": "wield", "item": "sling"})


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func test_shot_hits_first_in_line() -> void:
	var z := _zone(["H..........."])
	_sling(z, 1)
	_ok(z, {"type": "reload"})
	_add(z, "islander", "near", Vector2i(4, 0))
	_add(z, "islander", "far", Vector2i(7, 0))
	var shot := z.fire_preview(Vector2i(7, 0))
	assert_bool(shot["ok"]).is_true()
	assert_str(str(shot["hit"])).is_equal("near")
	_ok(z, {"type": "fire", "to": Vector2i(7, 0)})
	assert_int(z.deeds.of_type("hero_shot").size()).is_equal(1)
	assert_str(str(z.deeds.of_type("hero_shot")[0]["target"])).is_equal("near")


func test_shot_preview_matches_result() -> void:
	var z := _zone(["H.....h....."])
	_sling(z, 1)
	_ok(z, {"type": "reload"})
	var hound: Entity = _add(z, "rail_hound", "hound", Vector2i(6, 0))
	var shot := z.fire_preview(hound.pos)
	var body := (hound.get_part("Anatomy") as Anatomy).body
	var before := body.part(str(shot["part"])).hp
	_ok(z, {"type": "fire", "to": hound.pos})
	var dealt := before - body.part(str(shot["part"])).hp
	assert_int(dealt).is_equal(mini(before, int(shot["damage"])))
	assert_int(int(shot["damage"])).is_greater(0)
	# The stone lies where it struck.
	assert_object((z.entities["stone_0"] as Entity).pos).is_equal(Vector2i(6, 0))


func test_reload_and_ammo() -> void:
	var z := _zone(["H......."])
	_sling(z, 1)
	assert_str(str(z.act({"type": "fire", "to": Vector2i(5, 0)})["reason"])).is_equal("not_loaded")
	var t := z.now
	_ok(z, {"type": "reload"})
	assert_int(z.now).is_greater(t)
	assert_bool((z.hero().get_part("Inventory") as Inventory).items.has("stone_0")).is_false()
	assert_str(str(z.act({"type": "reload"})["reason"])).is_equal("already_loaded")
	_ok(z, {"type": "fire", "to": Vector2i(5, 0)})
	assert_str(str(z.act({"type": "reload"})["reason"])).is_equal("no_ammo")
	assert_str(str(z.act({"type": "fire", "to": Vector2i(30, 0)})["reason"])).is_equal("not_loaded")


func test_firing_makes_noise() -> void:
	var z := _zone(["H..............", "..............."])
	_sling(z, 1)
	_ok(z, {"type": "reload"})
	var bull := _add(z, "seal_bull", "bull", Vector2i(14, 1))
	(bull.get_part("Brain") as Brain).sight = 1
	z.plan_all()
	_ok(z, {"type": "fire", "to": Vector2i(6, 0)})
	assert_object(z.lure).is_equal(Vector2i(6, 0))


## Found by the Q5 gate: a round in a loaded sling goes with the hero into the next zone.
func test_loaded_round_crosses_with_the_hero() -> void:
	var hero := Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero
	var w := World.new_game(hero, db, "church_bay", 6 * 60)
	var z := w.active
	TestKit.q5_kit(z)
	var inv := z.hero().get_part("Inventory") as Inventory
	var sling := ""
	for item_id in inv.items:
		if (z.entities[item_id] as Entity).blueprint == "sling":
			sling = item_id
	assert_bool(z.act({"type": "wield", "item": sling})["ok"]).is_true()
	assert_bool(z.act({"type": "reload"})["ok"]).is_true()
	var round_id := (z.held_missile(z.hero()) as MissileWeapon).loaded
	z.hero().pos = Vector2i(0, 1)
	z.plan_all()
	assert_bool(w.act({"type": "step", "to": Vector2i(-1, 1)})["ok"]).is_true()
	assert_str(w.active.id).is_equal("brockley")
	assert_bool(w.active.entities.has(round_id)).is_true()
	assert_bool(z.entities.has(round_id)).is_false()
	assert_str((w.active.held_missile(w.active.hero()) as MissileWeapon).loaded).is_equal(round_id)


## Review fix C1: aiming never spends a mark or scrap; the shown damage is the damage dealt.
func test_fire_preview_spends_nothing() -> void:
	var z := _zone(["H.......", "........"])
	_sling(z, 1)
	_ok(z, {"type": "reload"})
	var hound := _add(z, "rail_hound", "hound", Vector2i(5, 0))
	var powers := z.hero().get_part("SystemPowers") as SystemPowers
	powers.marks[hound.id] = true
	powers.scrap = 2
	var first := z.fire_preview(hound.pos)
	for i in 3:
		assert_int(int(z.fire_preview(hound.pos)["damage"])).is_equal(int(first["damage"]))
	assert_bool(powers.marks.has(hound.id)).is_true()
	assert_int(powers.scrap).is_equal(2)
	var hp := (hound.get_part("Anatomy") as Anatomy).body.part(str(first["part"])).hp
	_ok(z, {"type": "fire", "to": hound.pos})
	assert_int(hp - (hound.get_part("Anatomy") as Anatomy).body.part(str(first["part"])).hp).is_equal(mini(hp, int(first["damage"])))
	assert_bool(powers.marks.has(hound.id)).is_false()  # the shot itself spends them
	assert_int(powers.scrap).is_equal(1)
