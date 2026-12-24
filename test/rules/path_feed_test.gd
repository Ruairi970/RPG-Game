extends GdUnitTestSuite
## Q8.1 task 1 and 2 (docs/plans/q8-classes.md): what the hero does in the world fills their path
## (Hero.journal) through content rules, once per key, and only for deeds the hero earned.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(archetype := "wildcaller", origin := "electrician") -> Hero:
	var made := Hero.create(db, "h", "T", origin, "ordinary", PackedStringArray(), "coppervein", archetype)
	assert_bool(made["ok"]).override_failure_message(str(made["error"])).is_true()
	return made["hero"]


## Hero at H; creatures of `blueprint` at each r, ids foe0, foe1, ...
func _arena(rows: Array, hero: Hero, blueprint := "system_ram") -> Zone:
	var z := Zone.new()
	z.id = "arena"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.add(Zone.hero_entity(hero, db), z.grid.markers["H"][0], true)
	z.attach_hero(hero)
	var i := 0
	for at: Vector2i in z.grid.markers.get("r", []):
		z.add(db.blueprints.spawn(blueprint, "foe%d" % i), at)
		i += 1
	return z


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func _torso(e: Entity) -> BodyPart:
	return (e.get_part("Anatomy") as Anatomy).body.part("torso")


func _path(hero: Hero, kind: String) -> Array:
	return hero.journal.of_kind(kind)


func test_every_path_rule_names_a_deed_and_a_kind() -> void:
	assert_bool(db.path_rules.is_empty()).is_false()
	for rid: String in db.path_rules:
		var r: PathRuleDef = db.path_rules[rid]
		assert_str(r.deed).is_not_empty()
		assert_str(r.kind).is_not_empty()
		assert_str(r.text).is_not_empty()
	assert_array(Array(db.validate_path_rules())).is_empty()


func test_a_kill_by_mark_records_its_means_and_one_path_entry() -> void:
	var hero := _hero()
	var z := _arena(["H...r"], hero)
	_torso(z.entities["foe0"]).hp = 1
	_ok(z, {"type": "mark", "target": "foe0"})
	var kills := z.deeds.of_type("killed")
	assert_int(kills.size()).is_equal(1)
	assert_str(str(kills[0]["means"])).is_equal("power:mark")
	var entries := _path(hero, "power_kill")
	assert_int(entries.size()).is_equal(1)
	assert_str(str(entries[0]["target_kind"])).is_equal("system_ram")
	assert_str(str(entries[0]["text"])).contains("System ram")


func test_a_kill_by_a_plain_strike_is_not_a_power_kill() -> void:
	var hero := _hero("breaker", "butcher")
	var z := _arena(["Hr"], hero)
	_torso(z.entities["foe0"]).hp = 1
	_ok(z, {"type": "strike", "target": "foe0", "part": "torso"})
	assert_bool(z.deeds.of_type("killed").is_empty()).is_false()
	assert_str(str(z.deeds.of_type("killed")[0]["means"])).is_equal("strike")
	assert_bool(_path(hero, "power_kill").is_empty()).is_true()


func test_the_same_deed_seen_twice_pays_the_path_once() -> void:
	var hero := _hero()
	var z := _arena(["H...r"], hero)
	_torso(z.entities["foe0"]).hp = 1
	_ok(z, {"type": "mark", "target": "foe0"})
	PathFeed.observe(z, 0)  # a reload or a second look at the same log
	assert_int(_path(hero, "power_kill").size()).is_equal(1)
	var again := Hero.from_dict(hero.to_dict())
	z.attach_hero(again)
	PathFeed.observe(z, 0)
	assert_int(_path(again, "power_kill").size()).is_equal(1)


func test_a_deed_someone_else_earned_gives_the_hero_nothing() -> void:
	var hero := _hero()
	var z := _arena(["H...r"], hero)
	z.deeds.record("killed", z.turn(), {"actor": "foe0", "target": "x", "target_kind": "system_ram", "means": "power:mark", "credit": DeedLog.CREDIT_NONE})
	PathFeed.observe(z, 0)
	assert_bool(_path(hero, "power_kill").is_empty()).is_true()


## A shown attack aimed at the hero that never lands because the hero stepped out of reach.
func test_stepping_out_of_a_shown_attack_spoils_it() -> void:
	var hero := _hero("breaker", "butcher")
	var z := _arena(["....", ".Hr.", "...."], hero)
	z.plan_all()
	_ok(z, {"type": "wait"})  # the ram shows its blow
	assert_str(str(z.intent_of("foe0").get("kind", ""))).is_equal("melee")
	_ok(z, {"type": "step", "to": Vector2i(0, 1)})
	var spoiled := z.deeds.of_type("spoiled")
	assert_int(spoiled.size()).is_equal(1)
	assert_str(str(spoiled[0]["target"])).is_equal("foe0")
	assert_str(str(spoiled[0]["credit"])).is_equal(DeedLog.CREDIT_PLAYER)
	assert_int(_path(hero, "spoiled").size()).is_equal(1)


## Killing a creature whose attack on you is on show spoils it too.
func test_killing_an_attacker_before_its_blow_spoils_it() -> void:
	var hero := _hero("breaker", "butcher")
	var z := _arena(["Hr"], hero)
	z.plan_all()
	_ok(z, {"type": "wait"})
	assert_bool(bool(z.intent_of("foe0").get("ready", false))).is_true()
	_torso(z.entities["foe0"]).hp = 1
	_ok(z, {"type": "strike", "target": "foe0", "part": "torso"})
	assert_int(z.deeds.of_type("spoiled").size()).is_equal(1)


func test_crafting_and_modding_fill_the_path_once_per_recipe() -> void:
	var hero := _hero("artificer", "electrician")
	var z := _arena(["H..."], hero)
	z.deeds.record("crafted", z.turn(), {"actor": "h", "recipe": "torch", "credit": DeedLog.CREDIT_PLAYER})
	z.deeds.record("crafted", z.turn(), {"actor": "h", "recipe": "torch", "credit": DeedLog.CREDIT_PLAYER})
	z.deeds.record("modded", z.turn(), {"actor": "h", "item": "knife", "mod": "sharp", "credit": DeedLog.CREDIT_PLAYER})
	PathFeed.observe(z, 0)
	assert_int(_path(hero, "crafted").size()).is_equal(1)
	assert_int(_path(hero, "modded").size()).is_equal(1)


## Review finding 2: a creature someone else killed gave the hero a spoiled blow.
func test_a_kill_by_someone_else_spoils_nothing_for_the_hero() -> void:
	var hero := _hero("breaker", "butcher")
	var z := _arena(["Hr"], hero)
	z.plan_all()
	_ok(z, {"type": "wait"})
	assert_bool(bool(z.intent_of("foe0").get("ready", false))).is_true()
	var other := db.blueprints.spawn("islander", "bystander")
	z.add(other, z.place_near(other, Vector2i(1, 0)))
	_torso(z.entities["foe0"]).hp = 1
	z.hurt(z.entities["foe0"], "torso", 1, other)
	assert_bool(z.deeds.of_type("spoiled").is_empty()).is_true()
