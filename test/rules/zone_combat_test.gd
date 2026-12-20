extends GdUnitTestSuite
## Bones 1, Task 5: brains, factions, shown intents and melee with penetration.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(stats: Dictionary = {}) -> Hero:
	var made := Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker", stats)
	assert_bool(made["ok"]).override_failure_message(str(made["error"])).is_true()
	return made["hero"]


## A zone from rows: H is the hero; other markers spawn the given blueprints.
func _zone(rows: Array, spawns: Dictionary = {}) -> Zone:
	var z := Zone.new()
	z.id = "arena"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.add(Zone.hero_entity(_hero(), db), z.grid.markers["H"][0], true)
	for mark: String in spawns:
		var i := 0
		for p: Vector2i in z.grid.markers.get(mark, []):
			var id := str(spawns[mark]) if z.grid.markers[mark].size() == 1 else "%s_%d" % [spawns[mark], i]
			z.add(db.blueprints.spawn(str(spawns[mark]), id), p)
			i += 1
	return z


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func _body(e: Entity) -> Body:
	return (e.get_part("Anatomy") as Anatomy).body


func test_every_enemy_shows_its_next_action() -> void:
	var z := _zone([
		"##############",
		"#....:.......#",
		"#.H......=...#",
		"#....~~......#",
		"#.....~~...h.#",
		"#..::......h.#",
		"##############",
	], {"h": "rail_hound"})
	for eid in z.actors():
		if eid != z.hero_id:
			assert_bool(z.intent_of(eid).is_empty()).override_failure_message(eid).is_false()
			assert_str(z.describe_intent(eid)).is_not_empty()


func test_shown_melee_lands_if_you_stay() -> void:
	var z := _zone(["Hr.."], {"r": "system_ram"})
	assert_str(str(z.intent_of("system_ram")["kind"])).is_equal("melee")
	var before := _body(z.hero()).part("torso").hp
	_ok(z, {"type": "wait"})
	assert_int(_body(z.hero()).part("torso").hp).is_equal(before - 2)


func test_stepping_away_turns_the_blow_into_a_follow() -> void:
	var z := _zone([".....", ".Hr..", "....."], {"r": "system_ram"})
	var hp := _body(z.hero()).part("torso").hp
	_ok(z, {"type": "step", "to": Vector2i(0, 1)})
	assert_int(_body(z.hero()).part("torso").hp).is_equal(hp)
	assert_bool(TileGrid.is_adjacent(z.entities["system_ram"].pos, z.hero().pos)).is_true()  # it followed


func test_critical_condition_then_death() -> void:
	var z := _zone(["Hr"], {"r": "system_ram"})
	(z.entities["system_ram"].get_part("MeleeWeapon") as MeleeWeapon).damage = 20
	z.plan_all()
	_ok(z, {"type": "wait"})
	assert_bool(CriticalCondition.is_critical(z.hero())).is_true()
	assert_bool(_body(z.hero()).is_dead()).is_false()
	_ok(z, {"type": "wait"})
	assert_bool(_body(z.hero()).is_dead()).is_true()
	assert_int(z.deeds.of_type("critical").size()).is_equal(1)
	assert_int(z.deeds.of_type("killed").size()).is_equal(1)


func test_strength_sets_the_strike() -> void:
	var weak := Zone.hero_entity(_hero(), db)
	var strong := Zone.hero_entity(_hero({"str": 4}), db)  # Strength 8, the most creation allows (Q5)
	var weak_fists := weak.get_part("MeleeWeapon") as MeleeWeapon
	var strong_fists := strong.get_part("MeleeWeapon") as MeleeWeapon
	assert_int(strong_fists.damage).is_greater(weak_fists.damage - 1)
	assert_int(strong_fists.damage).is_equal(4)
	assert_int(strong_fists.pv).is_equal(1)
	assert_int(strong_fists.max_pv).is_equal(3)


func test_penetrations_by_band() -> void:
	assert_int(Combat.penetrations(1, 0)).is_equal(1)
	assert_int(Combat.penetrations(0, 0)).is_equal(1)
	assert_int(Combat.penetrations(-1, 0)).is_equal(0)
	assert_int(Combat.penetrations(3, 0)).is_equal(2)
	assert_int(Combat.penetrations(6, 0)).is_equal(3)
	assert_int(Combat.penetrations(9, 0)).is_equal(3)


func test_armor_turns_a_blow_aside() -> void:
	var z := _zone([".Hr."], {"r": "system_ram"})
	var ram: Entity = z.entities["system_ram"]
	var head_hp := _body(ram).part("head").hp
	assert_str(Combat.explain(z, z.hero(), ram, "head")).contains("AV 2")
	_ok(z, {"type": "strike", "target": "system_ram", "part": "head"})
	assert_int(_body(ram).part("head").hp).is_equal(head_hp)
	var struck := z.deeds.of_type("hero_struck")
	assert_int(struck.size()).is_equal(1)
	assert_int(int(struck[0]["pens"])).is_equal(0)


func test_islanders_are_not_hostile_until_you_hurt_one() -> void:
	var z := _zone([".Hi."], {"i": "islander"})
	var islander: Entity = z.entities["islander"]
	assert_bool(Factions.hostile(z, islander, z.hero())).is_false()
	assert_str(str(z.intent_of("islander")["kind"])).is_not_equal("melee")
	_ok(z, {"type": "strike", "target": "islander", "part": "torso"})
	var brain := islander.get_part("Brain") as Brain
	assert_int(brain.opinion_of(z.hero_id, z.now)).is_equal(-100)
	assert_bool(Factions.hostile(z, islander, z.hero())).is_true()
	assert_str(str(z.intent_of("islander")["kind"])).is_equal("melee")


func test_beasts_attack_islanders_too() -> void:
	var z := _zone(["H.........ri"], {"r": "system_ram", "i": "islander"})
	var it := z.intent_of("system_ram")
	assert_str(str(it["kind"])).is_equal("melee")
	assert_str(str(it["target"])).is_equal("islander")
	assert_str(z.describe_intent("system_ram")).contains("Islander")


## Stand and fight: strike the nearest adjacent hostile, else step toward the nearest one.
func _brawl(z: Zone, limit := 80) -> void:
	for n in limit:
		var target: Entity = null
		for eid in z.actors():
			var e: Entity = z.entities[eid]
			if eid != z.hero_id and Factions.hostile(z, e, z.hero()) and (target == null or TileGrid.distance(e.pos, z.hero().pos) < TileGrid.distance(target.pos, z.hero().pos)):
				target = e
		if target == null or not z.is_alive(z.hero()):
			return
		if TileGrid.is_adjacent(target.pos, z.hero().pos):
			z.act({"type": "strike", "target": target.id, "part": "torso"})
		else:
			var steps := z.grid.path(z.hero().pos, target.pos, {}, true)
			if steps.is_empty() or not z.act({"type": "step", "to": steps[0]})["ok"]:
				z.act({"type": "wait"})


func test_a_breaker_wins_the_platform_by_standing_and_fighting() -> void:
	var z := Zones.build("platform", _hero(), db)
	_brawl(z)
	assert_bool(z.is_alive(z.hero())).is_true()
	assert_int(z.deeds.of_type("killed").size()).is_equal(2)


func test_an_attack_is_shown_for_a_turn_before_it_lands() -> void:
	var z := _zone([".Hi."], {"i": "islander"})
	var torso := _body(z.hero()).part("torso")
	var hp := torso.hp
	_ok(z, {"type": "strike", "target": "islander", "part": "torso"})
	assert_int(torso.hp).is_equal(hp)  # angered, but the blow is only shown so far
	var it := z.intent_of("islander")
	assert_str(str(it["kind"])).is_equal("melee")
	_ok(z, {"type": "wait"})
	assert_int(torso.hp).is_equal(hp - int(it["damage"]))


func test_stepping_beside_a_follower_does_not_get_you_hit_unwarned() -> void:
	var z := _zone([".....", "H.r.."], {"r": "system_ram"})
	assert_str(str(z.intent_of("system_ram")["kind"])).is_equal("move")
	var torso := _body(z.hero()).part("torso")
	var hp := torso.hp
	_ok(z, {"type": "step", "to": Vector2i(1, 0)})
	assert_int(torso.hp).is_equal(hp)
	assert_str(str(z.intent_of("system_ram")["kind"])).is_equal("melee")
	_ok(z, {"type": "wait"})
	assert_int(torso.hp).is_less(hp)


func test_a_quick_creature_bites_once_per_shown_bite() -> void:
	var z := _zone(["Hh.."], {"h": "rail_hound"})
	var shown := int(z.intent_of("rail_hound")["damage"])
	var total := 0
	for part_id: String in _body(z.hero()).parts:
		total += _body(z.hero()).part(part_id).hp
	_ok(z, {"type": "wait"})
	var after := 0
	for part_id: String in _body(z.hero()).parts:
		after += _body(z.hero()).part(part_id).hp
	assert_int(total - after).is_equal(shown)
