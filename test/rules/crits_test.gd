extends GdUnitTestSuite
## Bones 3, Task 2: weapon classes, crits and riders (Caves of Qud), with crits triggered by
## shown conditions instead of a natural 20.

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
	return z


func _add(z: Zone, blueprint: String, eid: String, at: Vector2i) -> Entity:
	var e := db.blueprints.spawn(blueprint, eid)
	z.add(e, at)
	z.plan_all()
	return e


func _arm(z: Zone, blueprint: String) -> void:
	var w := db.blueprints.spawn(blueprint, blueprint)
	z.give(z.hero(), w)
	(z.hero().get_part("Inventory") as Inventory).wielded = w.id


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func test_unaware_and_flanked_each_crit() -> void:
	var z := _zone(["H.......", "........", "........"])
	var cathal := _add(z, "islander", "cathal", Vector2i(1, 0))
	(cathal.get_part("Brain") as Brain).fears = PackedStringArray()
	var p := Combat.preview(z.hero(), cathal, "torso", 0, z)
	assert_str(str(p["crit"])).is_equal("unaware")
	assert_int(int(p["pv"])).is_equal(2)  # fists PV 1, +1 for the crit
	var hound := _add(z, "rail_hound", "hound", Vector2i(4, 1))
	z.hero().pos = Vector2i(3, 1)
	z.plan_all()
	assert_str(str(Combat.preview(z.hero(), hound, "torso", 0, z)["crit"])).is_equal("")  # it is hunting you
	var ally := _add(z, "islander", "ally", Vector2i(5, 1))
	var brain := ally.get_part("Brain") as Brain
	brain.fears = PackedStringArray()
	brain.tags = PackedStringArray()
	brain.push_goal({"kind": "follow", "leader": z.hero_id})
	z.plan_all()
	assert_str(str(Combat.preview(z.hero(), hound, "torso", 0, z)["crit"])).is_equal("flanked")
	assert_str(Combat.explain(z, z.hero(), hound, "torso")).contains("Crit: flanked")


func test_crit_conditions_do_not_stack() -> void:
	var z := _zone(["H.......", "........"])
	var cathal := _add(z, "islander", "cathal", Vector2i(2, 0))
	(cathal.get_part("Brain") as Brain).fears = PackedStringArray()
	z.hero().pos = Vector2i(1, 0)
	var ally := _add(z, "rail_hound", "ally", Vector2i(3, 0))  # hostile to Cathal, on the far side
	(ally.get_part("Brain") as Brain).faction = "islanders_foe"
	z.plan_all()
	var p := Combat.preview(z.hero(), cathal, "torso", 0, z)
	assert_str(str(p["crit"])).is_not_empty()
	assert_int(int(p["pv"])).is_equal(2)


func test_riders_bleed_cleave_daze_pierce() -> void:
	# Bleed: a knife crit leaves the struck part losing 1 a turn for 3 turns.
	var z := _zone(["H.......", "........"])
	var cathal := _add(z, "islander", "cathal", Vector2i(1, 0))
	(cathal.get_part("Brain") as Brain).fears = PackedStringArray()
	_arm(z, "knife")
	var body := (cathal.get_part("Anatomy") as Anatomy).body
	var before := body.part("torso").hp
	_ok(z, {"type": "strike", "target": "cathal", "part": "torso"})
	var after_blow := body.part("torso").hp
	assert_int(after_blow).is_less(before)
	for i in 4:
		_ok(z, {"type": "wait"})
	assert_bool(Effects.of(cathal).has("bleeding")).is_false()  # three turns, then it stops
	assert_int(body.part("torso").hp).is_less(after_blow)
	assert_bool(Combat.explain(z, z.hero(), cathal, "head").is_empty()).is_false()
	# Cleave: a hatchet crit takes 1 AV off the struck part.
	var z2 := _zone(["H.......", "........"])
	var target := _add(z2, "islander", "target", Vector2i(1, 0))
	(target.get_part("Brain") as Brain).fears = PackedStringArray()
	var armor := PartRegistry.create("Armor") as Armor
	armor.av = {"*": 2}
	target.add_part(armor)
	_arm(z2, "hatchet")
	_ok(z2, {"type": "strike", "target": "target", "part": "torso"})
	assert_int(Combat.armor_value(target, "torso", z2)).is_equal(1)
	assert_int(Combat.armor_value(target, "head", z2)).is_equal(2)
	# Pierce: a spear crit adds a further +1 PV.
	var z3 := _zone(["H.......", "........"])
	var other := _add(z3, "islander", "other", Vector2i(1, 0))
	_arm(z3, "spear")
	assert_int(int(Combat.preview(z3.hero(), other, "torso", 0, z3)["pv"])).is_equal(5)  # 3 + crit 1 + pierce 1


func test_daze_never_skips_a_turn() -> void:
	var z := _zone(["H.......", "........"])
	var hound := _add(z, "rail_hound", "hound", Vector2i(3, 0))
	_arm(z, "cudgel")
	(hound.get_part("Brain") as Brain).goals = []
	# Strike it while it is not yet hunting you: an unaware crit dazes it.
	hound.pos = Vector2i(1, 0)
	(hound.get_part("Brain") as Brain).sight = 0
	var effects_before: int = Effects.of(hound).list.size()
	z.hero_data = z.hero_data
	var p := Combat.preview(z.hero(), hound, "torso", 0, z)
	if str(p["crit"]) == "":
		(hound.get_part("Brain") as Brain).goals = []
	Combat.strike(z, z.hero(), hound, "leg_fl", 0)  # a leg, so the blow does not kill it
	assert_bool(Effects.of(hound).has("dazed")).is_true()
	assert_int(Effects.of(hound).list.size()).is_greater(effects_before)
	var at := int(z.next_at["hound"])
	var normal := z.delay(hound, Zone.ACTION_COST)
	z.plan_all()
	var spent := z.execute(hound)
	assert_int(spent).is_equal(2 * normal)  # it still acts; the action takes twice as long
	assert_bool(Effects.of(hound).has("dazed")).is_false()
	assert_int(at).is_greater_equal(0)


## Found in Q5 captures: a creature you hurt knows about you afterwards, so the next shot is
## not another unaware crit (Qud: being attacked makes a creature aware of the attacker).
func test_a_hit_makes_them_aware() -> void:
	var z := _zone(["H.......", "........"])
	var bull := _add(z, "seal_bull", "bull", Vector2i(6, 0))  # sees 2 tiles: it hasn't seen you
	assert_str(Combat.crit_reason(z, z.hero(), bull)).is_equal("unaware")
	z.hurt(bull, "torso", 1, z.hero())
	assert_str(Combat.crit_reason(z, z.hero(), bull)).is_empty()
	z.plan_all()
	assert_str(Combat.crit_reason(z, z.hero(), bull)).is_empty()  # still hunting you after it replans
