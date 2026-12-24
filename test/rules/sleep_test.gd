extends GdUnitTestSuite
## Q7 rework, task 2: sleep anywhere, as in Caves of Qud (Ruairi 2026-12-24). Time passes a turn at a
## time until you are healed, or until dawn when nothing needs healing; you wake when something
## hostile comes into sight or you are hurt; you can't sleep with something hostile in sight. Within
## 2 steps of an infirmary you regenerate twice as fast.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _zone(minute := 22 * 60) -> Zone:
	var z := Zone.new()
	z.now = minute * Zone.TICKS_PER_TURN
	z.id = "test_rest"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(["..............", "..............", "..............", "..............", "..............", "..............", "H............."]))
	z.hero_data = Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"]
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	var heart := db.blueprints.spawn("heart_stone", "heart")
	z.add(heart, Vector2i(6, 3))
	(heart.get_part("Sanctuary") as Sanctuary).claimed_by = z.hero_id
	z.plan_all()
	z.ticked_turn = z.turn()
	return z


func _torso(z: Zone) -> BodyPart:
	return (z.hero().get_part("Anatomy") as Anatomy).body.part("torso")


func test_you_sleep_anywhere_until_healed() -> void:
	var z := _zone(12 * 60)
	_torso(z).hp = _torso(z).max_hp - 3
	var turns_needed := ceili(300.0 / Healing.rate(z, z.hero()))
	var v := Rest.sleep(z)
	assert_bool(v["ok"]).is_true()
	assert_str(str(v["woke"])).is_equal("healed")
	assert_int(_torso(z).hp).is_equal(_torso(z).max_hp)
	assert_int(int(v["turns"])).is_between(turns_needed - 1, turns_needed + 1)
	assert_int(z.deeds.of_type("slept").size()).is_equal(1)


func test_with_nothing_to_heal_you_sleep_until_dawn() -> void:
	var z := _zone(22 * 60)
	var v := Rest.sleep(z)
	assert_str(str(v["woke"])).is_equal("dawn")
	assert_int(z.minute_of_day()).is_equal(6 * 60)


func test_you_cant_sleep_with_something_hostile_in_sight() -> void:
	var z := _zone()
	var hound := db.blueprints.spawn("rail_hound", "test_hound")
	(hound.get_part("Brain") as Brain).push_goal({"kind": "stay", "at": Vector2i(6, 6)})
	z.add(hound, Vector2i(6, 6))
	z.plan_all()
	assert_str(str(Rest.sleep(z)["reason"])).is_equal("hostile_in_sight")


func test_you_wake_when_something_hostile_comes_into_sight() -> void:
	var zone := _zone()
	zone.grid = TileGrid.from_layout(PackedStringArray(["..............", "..............", "..............", "#############.", "..............", "..............", ".............."]))
	zone.hero().pos = Vector2i(6, 6)
	var hound := db.blueprints.spawn("rail_hound", "test_hound")
	zone.add(hound, Vector2i(13, 0))
	(hound.get_part("Brain") as Brain).goals.insert(0, {"kind": "hunt", "target": zone.hero_id, "to": Vector2i(6, 6), "until": zone.turn() + 999})
	zone.plan_all()
	_torso(zone).hp = 1
	assert_str(Rest.refusal(zone, zone.hero())).is_equal("")
	var v := Rest.sleep(zone)
	assert_str(str(v["woke"])).is_equal("hostile_in_sight")
	assert_bool(_torso(zone).hp < _torso(zone).max_hp).is_true()
	assert_str(str(v["by"])).is_equal("test_hound")  # the play-through: say what woke you
	assert_str(str(zone.deeds.of_type("slept")[-1]["by"])).is_equal("test_hound")


func test_an_infirmary_nearby_doubles_the_rate() -> void:
	var z := _zone()
	var alone := Healing.rate(z, z.hero())
	Buildings.raise(z, z.hero_id, "infirmary", Vector2i(3, 4))
	z.hero().pos = Vector2i(2, 6)
	assert_int(Healing.rate(z, z.hero())).is_equal(alone * 2)
	z.hero().pos = Vector2i(0, 6)
	assert_int(Healing.rate(z, z.hero())).is_equal(alone)


## Ruairi's card (2026-12-24): a crippled limb takes about a day at the base rate; by an infirmary,
## half its own time. Sleep
## carries you through it and you wake healed, with a scar.
func test_sleeping_off_a_crippled_leg_by_the_infirmary_takes_half_a_day() -> void:
	var z := _zone(12 * 60)
	Buildings.raise(z, z.hero_id, "infirmary", Vector2i(3, 4))
	z.hero().pos = Vector2i(2, 6)
	var leg := (z.hero().get_part("Anatomy") as Anatomy).body.part("leg_l")
	leg.hp = 0
	leg.wounds.append("crippled")
	var doubled := Healing.rate(z, z.hero())
	z.hero().pos = Vector2i(0, 6)
	assert_int(Healing.rate(z, z.hero()) * 2).is_equal(doubled)  # the infirmary halves the time
	z.hero().pos = Vector2i(2, 6)
	var v := Rest.sleep(z)
	assert_str(str(v["woke"])).is_equal("healed")
	assert_int(int(v["turns"])).is_between(Healing.MEND / doubled, Healing.MEND / doubled + 60)
	assert_bool(leg.wounds.has("scar")).is_true()
