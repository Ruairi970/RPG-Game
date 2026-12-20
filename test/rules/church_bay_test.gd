extends GdUnitTestSuite
## Bones 1, Task 8: schedules, fleeing and a living Church Bay on Rathlin.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func test_schedule_entry_wraps_round_midnight() -> void:
	var s := PartRegistry.create("Schedule") as Schedule
	s.entries = [
		{"from": 360, "at": Vector2i(1, 1), "activity": "mending nets"},
		{"from": 720, "at": Vector2i(2, 2), "activity": "eating"},
		{"from": 1080, "at": Vector2i(3, 3), "activity": "resting"},
	]
	assert_str(str(s.entry_at(358)["activity"])).is_equal("resting")
	assert_str(str(s.entry_at(360)["activity"])).is_equal("mending nets")
	assert_str(str(s.entry_at(719)["activity"])).is_equal("mending nets")
	assert_str(str(s.entry_at(1439)["activity"])).is_equal("resting")


func test_cathal_walks_to_the_slip_in_the_morning() -> void:
	var z := Zones.build("church_bay", _hero(), db, 5 * 60 + 58)
	var cathal: Entity = z.entities["cathal"]
	var slip: Vector2i = z.grid.markers["1"][0]
	assert_object(cathal.pos).is_not_equal(slip)
	for i in 30:
		_ok(z, {"type": "wait"})
	assert_object(cathal.pos).is_equal(slip)
	assert_str(str(z.intent_of("cathal")["kind"])).is_equal("wait")
	assert_str(str(z.intent_of("cathal")["activity"])).is_equal("mending nets")
	assert_str(z.describe_intent("cathal")).is_equal("Mending nets.")


func test_cathal_flees_home_when_the_ram_sees_him() -> void:
	var z := Zones.build("church_bay", _hero(), db, 12 * 60)
	var cathal: Entity = z.entities["cathal"]
	var ram: Entity = z.entities["system_ram"]
	ram.pos = cathal.pos + Vector2i(3, 0)
	assert_bool(z.grid.can_see(ram.pos, cathal.pos)).is_true()
	z.plan_all()
	assert_str(str(z.intent_of("cathal")["kind"])).is_equal("flee")
	assert_str(z.describe_intent("cathal")).is_equal("Flees toward home.")
	assert_str(str(z.intent_of("system_ram")["kind"])).is_equal("move")


func test_blocked_schedule_waits_and_shows_it() -> void:
	var z := Zone.new()
	z.id = "lane"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(["iH."]))
	z.add(Zone.hero_entity(_hero(), db), Vector2i(1, 0), true)
	var islander := db.blueprints.spawn("islander", "islander")
	var schedule := PartRegistry.create("Schedule") as Schedule
	schedule.home = Vector2i(0, 0)
	schedule.entries = [{"from": 0, "at": Vector2i(2, 0), "activity": "mending nets"}]
	islander.add_part(schedule)
	z.add(islander, Vector2i(0, 0))
	assert_str(str(z.intent_of("islander")["kind"])).is_equal("wait")
	assert_str(z.describe_intent("islander")).is_equal("Waits: the way is blocked.")
	var t: int = z.next_at["islander"]
	_ok(z, {"type": "wait"})
	assert_int(z.next_at["islander"]).is_greater(t)
	assert_str(z.current()).is_equal(z.hero_id)


func test_church_bay_layout_is_valid() -> void:
	var rows: Array = Zones.LAYOUTS["church_bay"]
	assert_int(rows.size()).is_equal(20)
	for row: String in rows:
		assert_int(row.length()).is_equal(32)
	var grid := TileGrid.from_layout(PackedStringArray(rows))
	for mark: String in grid.markers:
		assert_bool(Zones.MARKERS.has(mark) or Zones.PLACES.has(mark)).override_failure_message(mark).is_true()
	var z := Zones.build("church_bay", _hero(), db)
	assert_object(z.hero().pos).is_equal(grid.markers["H"][0])
	assert_object(z.entities["cathal"].pos).is_equal(grid.markers["i"][0])
	assert_object(z.entities["system_ram"].pos).is_equal(grid.markers["r"][0])
	assert_str(z.name_of("cathal")).is_equal("Cathal")
	assert_int(z.minute_of_day()).is_equal(480)


func test_every_zone_builds() -> void:
	for zone_id: String in Zones.LAYOUTS:
		var z := Zones.build(zone_id, _hero(), db)
		assert_object(z).override_failure_message(zone_id).is_not_null()
		assert_str(z.hero_id).is_equal("hero")
		for eid in z.actors():
			if eid != z.hero_id:
				assert_bool(z.intent_of(eid).is_empty()).override_failure_message(eid).is_false()


func test_the_same_actions_replay_identically() -> void:
	var a := Zones.build("church_bay", _hero(), db, 5 * 60 + 50)
	var b := Zones.build("church_bay", _hero(), db, 5 * 60 + 50)
	var moves: Array = []
	for i in 40:
		match i % 4:
			0:
				moves.append({"type": "step", "to": Vector2i(7, 15)})
			1:
				moves.append({"type": "step", "to": Vector2i(6, 16)})
			_:
				moves.append({"type": "wait"})
	for m: Dictionary in moves:
		a.act(m)
		b.act(m)
	assert_str(JSON.stringify(a.to_dict())).is_equal(JSON.stringify(b.to_dict()))
	var back := Zone.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), db)
	assert_str(JSON.stringify(back.to_dict())).is_equal(JSON.stringify(a.to_dict()))


func test_cathal_keeps_fleeing_after_the_ram_hits_him() -> void:
	var z := Zones.build("church_bay", _hero(), db, 12 * 60)
	var cathal: Entity = z.entities["cathal"]
	var ram: Entity = z.entities["system_ram"]
	ram.pos = cathal.pos + Vector2i(1, 0)
	z.hurt(cathal, "arm_l", 1, ram)
	z.plan_all()
	assert_str(str(z.intent_of("cathal")["kind"])).is_equal("flee")


func test_the_ram_comes_down_and_cathal_runs() -> void:
	var z := Zones.build("church_bay", _hero(), db, 8 * 60)
	var fled := false
	for i in 60:
		_ok(z, {"type": "wait"})
		if str(z.intent_of("cathal").get("kind", "")) == "flee":
			fled = true
			break
	assert_bool(fled).override_failure_message("the ram never came near Cathal").is_true()
