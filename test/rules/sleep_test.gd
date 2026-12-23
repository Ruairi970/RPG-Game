extends GdUnitTestSuite
## Q7 Task 4: beds and sleep. Click a shelter you built, beside you, with a bed free: with nothing
## hostile in sight and the day nearly done, the night passes to 06:00 the way a frozen zone's time
## passes. Sleep heals 2 on every part that isn't crippled; a shelter near an infirmary heals them
## fully.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hub(minute := 22 * 60) -> Zone:
	var z := Zone.new()
	z.now = minute * Zone.TICKS_PER_TURN
	z.id = "test_hub"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(["............", "............", "............", "............", "............", "............", "H..........."]))
	z.hero_data = Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"]
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	var heart := db.blueprints.spawn("heart_stone", "heart")
	z.add(heart, Vector2i(6, 3))
	(heart.get_part("Sanctuary") as Sanctuary).claimed_by = z.hero_id
	z.plan_all()
	return z


func _put(z: Zone, kind: String, at: Vector2i) -> Entity:
	var e := db.blueprints.spawn((db.buildings[kind] as BuildingDef).blueprint, "test_%s_%d" % [kind, z.entities.size()])
	(e.get_part("Building") as Building).kind = kind
	(e.get_part("Building") as Building).owner = z.hero_id
	z.add(e, at)
	return e


func _hurt(z: Zone) -> void:
	var body := (z.hero().get_part("Anatomy") as Anatomy).body
	body.part("torso").hp = 3
	body.part("arm_l").hp = 0


func test_sleep_passes_the_night_and_heals_a_little() -> void:
	var z := _hub()
	var shelter := _put(z, "shelter", Vector2i(1, 6))
	_hurt(z)
	var torch := TestKit.hand(z, ["torch"])[0]
	var flame := (z.entities[torch] as Entity).get_part("LightSource") as LightSource
	flame.lit = true
	assert_bool(z.act({"type": "sleep", "target": shelter.id})["ok"]).is_true()
	assert_int(z.minute_of_day()).is_equal(6 * 60)
	assert_int(z.turn()).is_equal(30 * 60)
	var body := (z.hero().get_part("Anatomy") as Anatomy).body
	assert_int(body.part("torso").hp).is_equal(5)
	assert_int(body.part("arm_l").hp).is_equal(0)
	assert_bool(flame.lit).is_false()
	assert_int(z.deeds.of_type("slept").size()).is_equal(1)


func test_after_midnight_you_wake_the_same_morning() -> void:
	var z := _hub(2 * 60)
	var shelter := _put(z, "shelter", Vector2i(1, 6))
	assert_bool(z.act({"type": "sleep", "target": shelter.id})["ok"]).is_true()
	assert_int(z.turn()).is_equal(6 * 60)


func test_sleep_refusals_say_why() -> void:
	var z := _hub(14 * 60)
	var shelter := _put(z, "shelter", Vector2i(1, 6))
	assert_str(str(z.act({"type": "sleep", "target": shelter.id})["reason"])).is_equal("too_early_to_sleep")
	z.now = 22 * 60 * Zone.TICKS_PER_TURN
	var far := _put(z, "shelter", Vector2i(5, 6))
	assert_str(str(z.act({"type": "sleep", "target": far.id})["reason"])).is_equal("out_of_reach")
	var bench := _put(z, "workbench", Vector2i(0, 5))
	assert_str(str(z.act({"type": "sleep", "target": bench.id})["reason"])).is_equal("no_bed_here")
	var ram := db.blueprints.spawn("system_ram", "ram")
	z.add(ram, Vector2i(4, 4))
	z.plan_all()
	assert_str(str(z.act({"type": "sleep", "target": shelter.id})["reason"])).is_equal("hostile_in_sight_of_bed")
	z.entities.erase("ram")
	(shelter.get_part("Building") as Building).residents = PackedStringArray(["a", "b"])
	assert_str(str(z.act({"type": "sleep", "target": shelter.id})["reason"])).is_equal("no_free_bed")


func test_a_shelter_near_an_infirmary_heals_fully() -> void:
	var z := _hub()
	var shelter := _put(z, "shelter", Vector2i(4, 4))
	_put(z, "infirmary", Vector2i(5, 5))
	z.hero().pos = Vector2i(3, 4)
	z.plan_all()
	_hurt(z)
	Effects.of(z.hero()).add({"kind": "bleeding", "part": "torso", "turns": 3, "by": ""})
	assert_bool(z.act({"type": "sleep", "target": shelter.id})["ok"]).is_true()
	var body := (z.hero().get_part("Anatomy") as Anatomy).body
	assert_int(body.part("torso").hp).is_equal(body.part("torso").max_hp)
	assert_int(body.part("arm_l").hp).is_equal(0)
	assert_bool(Effects.of(z.hero()).has("bleeding")).is_false()


func test_people_are_where_their_morning_puts_them() -> void:
	var w := World.new_game(Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"], db, "church_bay", 22 * 60)
	var z := w.active
	var heart := db.blueprints.spawn("heart_stone", "test_heart")
	z.add(heart, Vector2i(30, 2))
	(heart.get_part("Sanctuary") as Sanctuary).claimed_by = z.hero_id
	var shelter := _put(z, "shelter", z.hero().pos + Vector2i(1, 0))
	var cathal: Entity = z.entities["cathal"]
	var alive_before := z.actors().size()
	assert_bool(z.act({"type": "sleep", "target": shelter.id})["ok"]).is_true()
	var entry := (cathal.get_part("Schedule") as Schedule).entry_at(z.minute_of_day())
	assert_that(cathal.pos).is_equal(entry["at"])
	assert_int(z.actors().size()).is_equal(alive_before)
