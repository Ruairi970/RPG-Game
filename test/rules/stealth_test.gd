extends GdUnitTestSuite
## Q6 Task 4: sneaking (Ruairi 17:29). Qud has no player stealth, so this borrows Cataclysm's
## without dice: a creature notices you within its sight, capped by the light where you stand,
## minus 2 while you sneak (1 if you are Loud), never below 1. Sneaking steps take twice as long.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(traits: PackedStringArray = []) -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", traits, "coppervein", "breaker")["hero"] as Hero


func _zone(minute: int, hero: Hero = null) -> Zone:
	var z := Zone.new()
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray([
		"H...............",
		"................",
		"................",
	]))
	z.now = minute * Zone.TICKS_PER_TURN
	z.hero_data = hero if hero != null else _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	z.plan_all()
	return z


func _hound(z: Zone, at: Vector2i) -> Entity:
	var e := db.blueprints.spawn("rail_hound", "hound")
	z.add(e, at)
	z.plan_all()
	return e


func _hunting_you(z: Zone, e: Entity) -> bool:
	for g: Dictionary in (e.get_part("Brain") as Brain).goals:
		if str(g["kind"]) == "kill" and str(g["target"]) == z.hero_id:
			return true
	return false


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func test_daylight_without_sneaking_is_unchanged() -> void:
	var z := _zone(12 * 60)
	var hound := _hound(z, Vector2i(8, 0))
	assert_int(Stealth.notice_range(z, hound, z.hero())).is_equal(Zone.SIGHT_RADIUS)
	assert_bool(_hunting_you(z, hound)).is_true()
	assert_bool(Stealth.sneaking(z.hero())).is_false()


func test_sneaking_cuts_notice_by_two() -> void:
	var z := _zone(12 * 60)
	var before := z.now
	_ok(z, {"type": "sneak"})
	assert_bool(Stealth.sneaking(z.hero())).is_true()
	var hound := _hound(z, Vector2i(7, 0))
	assert_int(Stealth.notice_range(z, hound, z.hero())).is_equal(Zone.SIGHT_RADIUS - 2)
	assert_bool(_hunting_you(z, hound)).is_false()
	# Each sneaking step takes twice as long as a walking one.
	var walk := z.step_delay(z.hero(), Vector2i(0, 1))
	assert_int(z.sneak_step_delay(z.hero(), Vector2i(0, 1))).is_equal(walk * 2)
	_ok(z, {"type": "step", "to": Vector2i(0, 1)})
	# Within six tiles it notices you.
	z.entities["hound"].pos = Vector2i(6, 1)
	z.plan_all()
	assert_bool(_hunting_you(z, hound)).is_true()
	# Stop sneaking: back to full sight.
	_ok(z, {"type": "sneak"})
	assert_bool(Stealth.sneaking(z.hero())).is_false()
	assert_int(z.now - before).is_greater(0)


func test_loud_sneaks_worse() -> void:
	var z := _zone(12 * 60, _hero(PackedStringArray(["loud"])))
	_ok(z, {"type": "sneak"})
	var hound := _hound(z, Vector2i(7, 0))
	assert_int(Stealth.notice_range(z, hound, z.hero())).is_equal(Zone.SIGHT_RADIUS - 1)
	assert_bool(_hunting_you(z, hound)).is_true()


func test_torch_light_beats_the_night_cap() -> void:
	var z := _zone(23 * 60)
	_ok(z, {"type": "sneak"})
	var hound := _hound(z, Vector2i(6, 0))
	# Night: the cap is 2; sneaking takes 2 off, but never below 1.
	assert_int(Stealth.notice_range(z, hound, z.hero())).is_equal(1)
	assert_bool(_hunting_you(z, hound)).is_false()
	# A torch lights your own tile, so the sneak cuts 2 from full sight, not from the cap.
	_ok(z, {"type": "light", "item": TestKit.hand(z, ["torch"])[0]})
	assert_int(Stealth.notice_range(z, hound, z.hero())).is_equal(Zone.SIGHT_RADIUS - 2)
	assert_bool(_hunting_you(z, hound)).is_true()


func test_sneak_past_the_seal_bull() -> void:
	var z := Zones.build_zone("east_light", db, 12 * 60)
	z.hero_data = _hero()
	var bull: Entity = z.entities["seal_bull"]
	z.add(Zone.hero_entity(z.hero_data, db), bull.pos + Vector2i(-2, -1), true)
	z.plan_all()
	assert_bool(_hunting_you(z, bull)).is_true()  # two tiles away, walking: it notices
	var sneaker := Zones.build_zone("east_light", db, 12 * 60)
	sneaker.hero_data = _hero()
	var bull2: Entity = sneaker.entities["seal_bull"]
	sneaker.add(Zone.hero_entity(sneaker.hero_data, db), bull2.pos + Vector2i(-2, -1), true)
	_ok(sneaker, {"type": "sneak"})
	assert_int(Stealth.notice_range(sneaker, bull2, sneaker.hero())).is_equal(1)
	assert_bool(_hunting_you(sneaker, bull2)).is_false()


func test_whistle_lures_a_sound_hunter() -> void:
	var z := Zones.build_zone("east_light", db, 12 * 60)
	z.hero_data = _hero()
	var bull: Entity = z.entities["seal_bull"]
	z.add(Zone.hero_entity(z.hero_data, db), bull.pos + Vector2i(-3, -3), true)
	z.plan_all()
	var whistle := TestKit.hand(z, ["bone_whistle"])[0]
	var spot := bull.pos + Vector2i(3, 2)
	assert_str(str(z.act({"type": "blow", "item": whistle, "to": bull.pos + Vector2i(12, 0)})["reason"])).is_equal("too_far")
	_ok(z, {"type": "blow", "item": whistle, "to": spot})
	var goals: Array = (bull.get_part("Brain") as Brain).goals
	assert_bool(goals.any(func(g: Dictionary) -> bool: return str(g["kind"]) == "investigate" and g["at"] == spot)).is_true()
	assert_bool(_hunting_you(z, bull)).is_false()
	assert_bool((z.hero().get_part("Inventory") as Inventory).items.has(whistle)).is_true()  # a whistle is not thrown away
