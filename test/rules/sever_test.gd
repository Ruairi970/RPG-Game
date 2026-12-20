extends GdUnitTestSuite
## Bones 3, Task 4: severing (Caves of Qud's dismemberment). An axe crit that brings a limb to
## 0 takes it off; it drops as an item, and the body works without it. Never the head or torso.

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


func _victim(z: Zone, eid := "cathal") -> Entity:
	var e := db.blueprints.spawn("islander", eid)
	(e.get_part("Render") as Render).name = "Cathal"
	(e.get_part("Brain") as Brain).fears = PackedStringArray()
	z.add(e, z.hero().pos + Vector2i(1, 0))
	z.plan_all()
	return e


func _hatchet(z: Zone) -> void:
	z.give(z.hero(), db.blueprints.spawn("hatchet", "hatchet"))
	(z.hero().get_part("Inventory") as Inventory).wielded = "hatchet"


func test_axe_crit_severs_limb_at_zero() -> void:
	var z := _zone(["H...", "...."])
	var cathal := _victim(z)
	_hatchet(z)
	assert_str(Combat.explain(z, z.hero(), cathal, "arm_l")).contains("sever")
	Combat.strike(z, z.hero(), cathal, "arm_l", 0)
	var body := (cathal.get_part("Anatomy") as Anatomy).body
	assert_bool(body.has_part("arm_l")).is_false()
	assert_bool(body.severed.has("arm_l")).is_true()
	assert_int(z.deeds.of_type("severed").size()).is_equal(1)
	var limb: Entity = z.entities["cathal_arm_l"]
	assert_object(limb.pos).is_equal(cathal.pos)
	assert_str(z.name_of(limb.id)).is_equal("Cathal's left arm")
	# A knife crit to the same place only bleeds.
	var z2 := _zone(["H...", "...."])
	var other := _victim(z2)
	z2.give(z2.hero(), db.blueprints.spawn("knife", "knife"))
	(z2.hero().get_part("Inventory") as Inventory).wielded = "knife"
	Combat.strike(z2, z2.hero(), other, "arm_l", 0)
	assert_bool((other.get_part("Anatomy") as Anatomy).body.has_part("arm_l")).is_true()


func test_severed_arm_drops_weapon() -> void:
	var z := _zone(["H...", "...."])
	var cathal := _victim(z)
	z.give(cathal, db.blueprints.spawn("spear", "spear"))
	(cathal.get_part("Inventory") as Inventory).wielded = "spear"
	_hatchet(z)
	Combat.strike(z, z.hero(), cathal, "arm_r", 0)
	assert_str((cathal.get_part("Inventory") as Inventory).wielded).is_equal("")
	assert_object((z.entities["spear"] as Entity).pos).is_equal(cathal.pos)
	# With no arms at all you can't wield anything.
	var hero_body := (z.hero().get_part("Anatomy") as Anatomy).body
	z.sever(z.hero(), "arm_l", null)
	z.sever(z.hero(), "arm_r", null)
	assert_bool(hero_body.has_part("arm_r")).is_false()
	assert_str((z.hero().get_part("Inventory") as Inventory).wielded).is_equal("")
	assert_object((z.entities["hatchet"] as Entity).pos).is_equal(z.hero().pos)  # it fell
	z.give(z.hero(), db.blueprints.spawn("knife", "knife"))
	assert_str(str(z.act({"type": "wield", "item": "knife"})["reason"])).is_equal("no_hand")


func test_one_leg_halves_move_speed() -> void:
	var z := _zone(["H...", "...."])
	var whole := z.step_delay(z.hero(), Vector2i(1, 0))
	z.sever(z.hero(), "leg_l", null)
	assert_int(z.step_delay(z.hero(), Vector2i(1, 0))).is_equal(whole * 2)
	assert_bool((z.hero().get_part("Anatomy") as Anatomy).body.can_walk()).is_true()
	z.sever(z.hero(), "leg_r", null)
	assert_bool((z.hero().get_part("Anatomy") as Anatomy).body.can_walk()).is_false()


func test_head_and_torso_never_sever() -> void:
	var z := _zone(["H...", "...."])
	var cathal := _victim(z)
	_hatchet(z)
	Combat.strike(z, z.hero(), cathal, "head", 0)
	var body := (cathal.get_part("Anatomy") as Anatomy).body
	assert_bool(body.has_part("head")).is_true()
	assert_bool(body.severed.is_empty()).is_true()
	assert_bool(z.sever(cathal, "torso", null)).is_false()


func test_severed_body_round_trips() -> void:
	var z := _zone(["H...", "...."])
	z.sever(z.hero(), "arm_l", null)
	var d := (z.hero().get_part("Anatomy") as Anatomy).to_dict()
	var back := PartRegistry.create("Anatomy") as Anatomy
	back.load_dict(JsonUtil.decode(JSON.parse_string(JSON.stringify(d))))
	assert_bool(back.body.severed.has("arm_l")).is_true()
	assert_bool(back.body.has_part("arm_l")).is_false()
