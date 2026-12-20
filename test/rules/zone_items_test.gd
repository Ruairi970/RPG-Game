extends GdUnitTestSuite
## Bones 1, Task 6: throw anything, pick it up again, noise and ranged intents.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _zone(rows: Array, spawns: Dictionary = {}) -> Zone:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN  # noon: these fights assume daylight (Q6 light)
	z.id = "arena"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	var hero := Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero
	z.add(Zone.hero_entity(hero, db), z.grid.markers["H"][0], true)
	for mark: String in spawns:
		z.add(db.blueprints.spawn(str(spawns[mark]), str(spawns[mark])), z.grid.markers[mark][0])
	return z


func _carry(z: Zone, blueprint: String, item_id: String) -> Entity:
	var item := db.blueprints.spawn(blueprint, item_id)
	assert_bool(z.give(z.hero(), item)).is_true()
	return item


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func _carried(z: Zone) -> PackedStringArray:
	return (z.hero().get_part("Inventory") as Inventory).items


func test_a_noisemaker_draws_a_sound_hunter_away() -> void:
	var z := _zone(["H.........", "..........", ".........s"], {"s": "seal_bull"})
	_carry(z, "noisemaker", "tin")
	_ok(z, {"type": "throw", "item": "tin", "to": Vector2i(5, 2)})
	var it := z.intent_of("seal_bull")
	assert_bool(bool(it["lured"])).is_true()
	assert_str(z.describe_intent("seal_bull")).is_equal("Moves toward the noise.")
	assert_bool(_carried(z).has("tin")).is_false()
	assert_object(z.entities["tin"].pos).is_equal(Vector2i(5, 2))


func test_throws_need_a_clear_line() -> void:
	var z := _zone(["H.#.r"], {"r": "system_ram"})
	_carry(z, "rock", "rock_0")
	assert_str(z.act({"type": "throw", "item": "rock_0", "to": Vector2i(4, 0)})["reason"]).is_equal("no_clear_line")
	assert_bool(_carried(z).has("rock_0")).is_true()


func test_ranged_attacks_hit_the_shown_tile_only() -> void:
	var z := _zone(["H...r", "....."], {"r": "system_ram"})
	(z.entities["system_ram"].get_part("Brain") as Brain).tags = PackedStringArray(["ranged"])
	z.plan_all()
	var it := z.intent_of("system_ram")
	assert_str(str(it["kind"])).is_equal("ranged")
	assert_array(it["tiles"]).contains([Vector2i(0, 0)])
	var torso := (z.hero().get_part("Anatomy") as Anatomy).body.part("torso")
	var hp := torso.hp
	_ok(z, {"type": "step", "to": Vector2i(0, 1)})
	assert_int(torso.hp).is_equal(hp)
	assert_int(z.deeds.of_type("enemy_missed").size()).is_equal(1)


func test_thrown_item_lands_before_a_wall() -> void:
	var z := _zone(["H...#."])
	_carry(z, "rock", "rock_0")
	_ok(z, {"type": "throw", "item": "rock_0", "to": Vector2i(4, 0)})
	assert_object(z.entities["rock_0"].pos).is_equal(Vector2i(3, 0))
	assert_bool(z.at(Vector2i(3, 0)).has("rock_0")).is_true()


func test_thrown_rock_hits_what_stands_where_it_lands() -> void:
	var z := _zone(["H...r"], {"r": "system_ram"})
	_carry(z, "rock", "rock_0")
	var head := (z.entities["system_ram"].get_part("Anatomy") as Anatomy).body.part("head")
	var hp := head.hp
	_ok(z, {"type": "throw", "item": "rock_0", "to": Vector2i(4, 0)})
	assert_int(head.hp).is_equal(hp - 1)
	assert_object(z.entities["rock_0"].pos).is_equal(Vector2i(4, 0))


func test_thrown_rock_can_be_picked_up_again() -> void:
	var z := _zone(["H...."])
	_carry(z, "rock", "rock_0")
	_ok(z, {"type": "throw", "item": "rock_0", "to": Vector2i(2, 0)})
	assert_bool(_carried(z).has("rock_0")).is_false()
	assert_str(z.act({"type": "pick_up", "item": "rock_0"})["reason"]).is_equal("out_of_reach")
	_ok(z, {"type": "step", "to": Vector2i(1, 0)})
	_ok(z, {"type": "pick_up", "item": "rock_0"})
	assert_bool(_carried(z).has("rock_0")).is_true()
	assert_object(z.entities["rock_0"].pos).is_equal(Zone.CARRIED)


func test_anything_light_can_be_thrown_heavy_things_cannot() -> void:
	var z := _zone(["Hf..."], {"f": "foghorn"})
	assert_str(z.act({"type": "pick_up", "item": "foghorn"})["reason"]).is_equal("too_heavy")
	var horn: Entity = z.entities["foghorn"]
	(z.hero().get_part("Inventory") as Inventory).items.append(horn.id)
	assert_str(z.act({"type": "throw", "item": "foghorn", "to": Vector2i(3, 0)})["reason"]).is_equal("too_heavy")
	_carry(z, "noisemaker", "tin")
	_ok(z, {"type": "throw", "item": "tin", "to": Vector2i(3, 0)})


func test_death_drops_what_was_carried() -> void:
	var z := _zone(["Hr."], {"r": "system_ram"})
	var ram: Entity = z.entities["system_ram"]
	z.give(ram, db.blueprints.spawn("rock", "ram_rock"))
	z.hurt(ram, "head", 99, z.hero())
	assert_object(z.entities["ram_rock"].pos).is_equal(ram.pos)
	assert_int((ram.get_part("Inventory") as Inventory).items.size()).is_equal(0)



func test_throw_preview_matches_the_throw() -> void:
	var z := _zone(["H...r"], {"r": "system_ram"})
	_carry(z, "rock", "rock_0")
	var preview := z.throw_preview("rock_0", Vector2i(4, 0))
	assert_bool(preview["ok"]).is_true()
	assert_object(preview["land"]).is_equal(Vector2i(4, 0))
	assert_str(str(preview["hit"])).is_equal("system_ram")
	assert_int(int(preview["damage"])).is_equal(1)
	var head := (z.entities["system_ram"].get_part("Anatomy") as Anatomy).body.part("head")
	var hp := head.hp
	_ok(z, {"type": "throw", "item": "rock_0", "to": Vector2i(4, 0)})
	assert_int(head.hp).is_equal(hp - int(preview["damage"]))
	assert_str(str(z.throw_preview("nope", Vector2i(1, 0))["reason"])).is_equal("not_carried")
