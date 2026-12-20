extends GdUnitTestSuite
## Bones 1, Task 7: the System powers (mark, hold, salvage) as a part of the hero.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(archetype := "breaker", origin := "butcher") -> Hero:
	var made := Hero.create(db, "h", "T", origin, "ordinary", PackedStringArray(), "coppervein", archetype)
	assert_bool(made["ok"]).override_failure_message(str(made["error"])).is_true()
	return made["hero"]


## Hero at H, a System ram at r with the given quickness and damage.
func _arena(rows: Array, quickness: int, damage: int, hero: Hero = null) -> Zone:
	var z := Zone.new()
	z.id = "arena"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.add(Zone.hero_entity(hero if hero != null else _hero(), db), z.grid.markers["H"][0], true)
	var ram := db.blueprints.spawn("system_ram", "foe")
	(ram.get_part("Speed") as Speed).quickness = quickness
	(ram.get_part("MeleeWeapon") as MeleeWeapon).damage = damage
	z.add(ram, z.grid.markers["r"][0])
	return z


func _powers(z: Zone) -> SystemPowers:
	return z.hero().get_part("SystemPowers") as SystemPowers


func _torso(e: Entity) -> BodyPart:
	return (e.get_part("Anatomy") as Anatomy).body.part("torso")


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func test_mark_costs_energy_hits_in_sight_and_adds_to_the_next_hit() -> void:
	var z := _arena(["H...r"], 25, 1, _hero("wildcaller", "electrician"))
	var p := _powers(z)
	var energy := p.energy
	_ok(z, {"type": "mark", "target": "foe"})
	assert_int(p.energy).is_equal(mini(p.max_energy, energy - 4 + p.restored))
	assert_int(_torso(z.entities["foe"]).hp).is_equal(5)
	assert_bool(p.marks.has("foe")).is_true()
	assert_int(p.take_bonus("foe")).is_equal(2)
	assert_bool(p.marks.has("foe")).is_false()


func test_mark_needs_sight_and_energy() -> void:
	var caller := _hero("wildcaller", "electrician")
	var z := _arena(["H.#.r"], 25, 1, caller)
	assert_str(z.act({"type": "mark", "target": "foe"})["reason"]).is_equal("not_in_sight")
	z = _arena(["H...r"], 25, 1, _hero("wildcaller", "electrician"))
	z.advance()
	_powers(z).energy = 3
	var t: int = z.next_at[z.hero_id]
	assert_str(z.act({"type": "mark", "target": "foe"})["reason"]).is_equal("not_enough_energy")
	assert_int(z.next_at[z.hero_id]).is_equal(t)
	assert_int(_powers(z).energy).is_equal(3)


func test_hold_takes_the_edge_off_the_next_blow() -> void:
	var z := _arena(["Hr"], 100, 3)
	var hp := _torso(z.hero()).hp
	_ok(z, {"type": "hold"})
	assert_int(_torso(z.hero()).hp).is_equal(hp - maxi(0, 3 - _powers(z).hold_value))
	assert_int(_powers(z).hold).is_equal(0)


func test_salvage_needs_a_wounded_enemy_and_adds_to_the_next_strike() -> void:
	var z := _arena(["Hr"], 25, 1, _hero("artificer", "electrician"))
	assert_str(z.act({"type": "salvage", "target": "foe"})["reason"]).is_equal("nothing_to_salvage")
	_ok(z, {"type": "strike", "target": "foe", "part": "torso"})
	_ok(z, {"type": "salvage", "target": "foe"})
	assert_int(_powers(z).scrap).is_equal(1)
	assert_str(z.act({"type": "salvage", "target": "foe"})["reason"]).is_equal("already_salvaged")
	var hp := _torso(z.entities["foe"]).hp
	var fists := Combat.weapon(z.hero())
	_ok(z, {"type": "strike", "target": "foe", "part": "torso"})
	assert_int(_torso(z.entities["foe"]).hp).is_equal(maxi(0, hp - int(fists["damage"]) - 2))
	assert_int(_powers(z).scrap).is_equal(0)


func test_archetype_actions_need_the_archetype() -> void:
	var z := _arena(["Hr"], 25, 1)  # a Breaker
	assert_str(z.act({"type": "mark", "target": "foe"})["reason"]).is_equal("not_learned")
	assert_str(z.act({"type": "salvage", "target": "foe"})["reason"]).is_equal("not_learned")


func test_powers_survive_a_save() -> void:
	var z := _arena(["H...r"], 25, 1, _hero("wildcaller", "electrician"))
	_ok(z, {"type": "mark", "target": "foe"})
	var saved := JSON.stringify(z.to_dict())
	var back := Zone.from_dict(JSON.parse_string(saved), db)
	assert_str(JSON.stringify(back.to_dict())).is_equal(saved)
	assert_bool((back.hero().get_part("SystemPowers") as SystemPowers).marks.has("foe")).is_true()
