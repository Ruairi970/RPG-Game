extends GdUnitTestSuite
## Bones 2, Task 5: a small goal stack (follow, stay), followers, and wielding a weapon.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func _zone(rows: Array) -> Zone:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN  # noon: these fights assume daylight (Q6 light)
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.hero_data = _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	return z


## A person who will stand and fight (no fear of beasts), following the hero.
func _follower(z: Zone, at: Vector2i, eid := "maren") -> Entity:
	var e := db.blueprints.spawn("islander", eid)
	var brain := e.get_part("Brain") as Brain
	brain.fears = PackedStringArray()
	brain.tags = PackedStringArray()
	brain.push_goal({"kind": "follow", "leader": z.hero_id})
	z.add(e, at)
	z.plan_all()
	return e


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func test_follower_keeps_within_two_tiles() -> void:
	var z := _zone(["H...............", "................"])
	var maren := _follower(z, Vector2i(1, 1))
	for x in range(1, 12):
		_ok(z, {"type": "step", "to": Vector2i(x, 0)})
		assert_int(TileGrid.distance(maren.pos, z.hero().pos)).is_less_equal(3)
	_ok(z, {"type": "wait"})
	_ok(z, {"type": "wait"})
	assert_int(TileGrid.distance(maren.pos, z.hero().pos)).is_less_equal(2)
	assert_str(z.describe_intent("maren")).is_equal("Following you.")


func test_stay_order_holds_position() -> void:
	var z := _zone(["H...............", "................"])
	var maren := _follower(z, Vector2i(1, 1))
	var brain := maren.get_part("Brain") as Brain
	brain.push_goal({"kind": "stay", "at": maren.pos})
	z.plan_all()
	for x in range(1, 8):
		_ok(z, {"type": "step", "to": Vector2i(x, 0)})
	assert_object(maren.pos).is_equal(Vector2i(1, 1))
	assert_str(z.describe_intent("maren")).is_equal("Waiting here.")
	brain.clear_goals("stay")
	z.plan_all()
	assert_str(str(brain.top_goal()["kind"])).is_equal("follow")
	assert_str(z.describe_intent("maren")).is_equal("Following you.")


func test_follower_attacks_what_attacks_the_leader() -> void:
	var z := _zone(["H.....r"])
	var maren := _follower(z, Vector2i(1, 0))
	z.add(db.blueprints.spawn("system_ram", "ram"), Vector2i(6, 0))
	z.plan_all()
	assert_bool(Factions.hostile(z, maren, z.entities["ram"])).is_true()
	assert_bool(Factions.hostile(z, maren, z.hero())).is_false()
	for i in 6:
		_ok(z, {"type": "wait"})
	assert_int(z.deeds.of_type("enemy_struck").filter(func(d: Dictionary) -> bool: return str(d["actor"]) == "maren").size()).is_greater(0)


func test_given_spear_is_wielded_if_better() -> void:
	var z := _zone(["Hm.."])
	var maren := _follower(z, Vector2i(1, 0))
	assert_str(str(Combat.weapon(maren, z)["name"])).is_equal("Fists")
	var spear := db.blueprints.spawn("spear", "spear")
	z.give(maren, spear)
	assert_bool(z.consider_wielding(maren)).is_true()
	assert_str((maren.get_part("Inventory") as Inventory).wielded).is_equal("spear")
	assert_str(str(Combat.weapon(maren, z)["name"])).is_equal("Spear")
	assert_int(int(Combat.preview(maren, z.hero(), "torso", 0, z)["damage"])).is_equal(6)  # PV 3 vs AV 0: 2 hits of 3
	# The hero can wield one too, and it changes the shown blow.
	var other := db.blueprints.spawn("spear", "spear_2")
	z.give(z.hero(), other)
	_ok(z, {"type": "wield", "item": "spear_2"})
	assert_str(str(Combat.weapon(z.hero(), z)["name"])).is_equal("Spear")
	# Maren isn't hunting you, so a blow at her would be an unaware crit (Q5): +1 PV, and a
	# spear pierces for +1 more.
	assert_str(Combat.explain(z, z.hero(), maren, "torso")).starts_with("Spear: PV 5")
	assert_str(str(z.act({"type": "wield", "item": "kit_none"})["reason"])).is_equal("not_carried")


func test_followers_cross_edges_and_the_sound_with_the_hero() -> void:
	var w := World.new_game(_hero(), db, "ballycastle_harbour", 7 * 60 + 50)
	var boat: Entity = w.active.entities["currach"]
	w.active.hero().pos = boat.pos + Vector2i(1, 1)
	var maren := _follower(w.active, boat.pos + Vector2i(1, 2), "ferry_hand")
	var far := _follower(w.active, Vector2i(25, 17), "far_off")
	assert_bool(w.act({"type": "row", "boat": "currach"})["ok"]).is_true()
	assert_str(w.active.id).is_equal("church_bay")
	assert_bool(w.active.entities.has("ferry_hand")).is_true()
	assert_bool(w.active.entities.has("far_off")).is_false()
	assert_int(TileGrid.distance(maren.pos, w.active.hero().pos)).is_less_equal(2)
	w.active.hero().pos = Vector2i(0, 1)
	maren.pos = Vector2i(1, 2)
	w.active.plan_all()
	assert_bool(w.act({"type": "step", "to": Vector2i(-1, 1)})["ok"]).is_true()
	assert_str(w.active.id).is_equal("brockley")
	assert_bool(w.active.entities.has("ferry_hand")).is_true()
	assert_object(far).is_not_null()


## Review fix I4: strike your own follower and they stop following you, and can turn on you.
func test_a_struck_follower_leaves_you() -> void:
	var z := _zone(["Hm.."])
	var maren := _follower(z, Vector2i(1, 0))
	_ok(z, {"type": "strike", "target": "maren", "part": "torso"})
	assert_str((maren.get_part("Brain") as Brain).leader()).is_equal("")
	assert_bool(Factions.hostile(z, maren, z.hero())).is_true()
