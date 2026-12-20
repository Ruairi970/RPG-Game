extends GdUnitTestSuite
## Bones 2, Task 1: a world of linked zones; zones you leave freeze and catch up.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func _ok(w: World, action: Dictionary) -> Dictionary:
	var result := w.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()
	return result


## Puts the hero on a tile of the active zone (test setup only).
func _put(w: World, at: Vector2i) -> void:
	w.active.hero().pos = at
	w.active.plan_all()


func test_step_off_west_edge_enters_brockley_on_its_east_edge() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60)
	_put(w, Vector2i(0, 1))
	var result := _ok(w, {"type": "step", "to": Vector2i(-1, 1)})
	assert_bool(result["crossed"]).is_true()
	assert_str(w.active.id).is_equal("brockley")
	assert_object(w.active.hero().pos).is_equal(Vector2i(w.active.grid.width - 1, 1))
	assert_bool(w.frozen.has("church_bay")).is_true()
	assert_bool(w.hero_data.visited.has("brockley")).is_true()


func test_edge_without_neighbour_blocks_and_arrival_finds_free_tile() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60)
	var slip_end := Vector2i(6, w.active.grid.height - 1)
	_put(w, slip_end)
	var refused := w.act({"type": "step", "to": slip_end + Vector2i(0, 1)})
	assert_bool(refused["ok"]).is_false()
	assert_str(str(refused["reason"])).is_equal("blocked")
	# Brockley's arrival tile is taken by a rock someone left: the hero lands on the nearest free tile.
	_put(w, Vector2i(0, 1))
	_ok(w, {"type": "step", "to": Vector2i(-1, 1)})
	_ok(w, {"type": "step", "to": Vector2i(w.active.grid.width, 1)})
	assert_str(w.active.id).is_equal("church_bay")
	var brockley: Dictionary = w.frozen["brockley"]["zone"]
	assert_str(str(brockley["id"])).is_equal("brockley")
	var z := Zone.from_dict(brockley, db)
	var arrival := Vector2i(z.grid.width - 1, 1)
	var boulder := db.blueprints.spawn("rock", "boulder")
	(boulder.get_part("Physics") as Physics).solid = true
	z.add(boulder, arrival)
	w.frozen["brockley"]["zone"] = z.to_dict()
	_put(w, Vector2i(0, 1))
	_ok(w, {"type": "step", "to": Vector2i(-1, 1)})
	var landed := w.active.hero().pos
	assert_object(landed).is_not_equal(arrival)
	assert_int(TileGrid.distance(landed, arrival)).is_equal(1)
	assert_bool(w.active.grid.blocks_move(landed)).is_false()


func test_returning_thaws_the_same_zone_not_a_new_one() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60)
	var rock_id := ""
	for eid: String in w.active.entities:
		if (w.active.entities[eid] as Entity).blueprint == "rock" and (w.active.entities[eid] as Entity).pos != Zone.CARRIED:
			rock_id = eid
	assert_str(rock_id).is_not_empty()
	w.active.entities[rock_id].pos = Vector2i(5, 5)
	_put(w, Vector2i(0, 1))
	_ok(w, {"type": "step", "to": Vector2i(-1, 1)})
	_ok(w, {"type": "step", "to": Vector2i(w.active.grid.width, 1)})
	assert_object((w.active.entities[rock_id] as Entity).pos).is_equal(Vector2i(5, 5))
	assert_bool(w.frozen.has("church_bay")).is_false()


func test_frozen_church_bay_catches_up_cathal_to_his_schedule() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60 + 10)
	var wall: Vector2i = w.active.grid.markers["2"][0]
	_put(w, Vector2i(0, 1))
	_ok(w, {"type": "step", "to": Vector2i(-1, 1)})
	var left_at := int(w.frozen["church_bay"]["left_at"])
	assert_int(left_at / Zone.TICKS_PER_TURN).is_between(6 * 60 + 10, 6 * 60 + 12)
	while w.active.minute_of_day() < 12 * 60 + 30:
		_ok(w, {"type": "wait"})
	_ok(w, {"type": "step", "to": Vector2i(w.active.grid.width, 1)})
	var cathal: Entity = w.active.entities["cathal"]
	assert_object(cathal.pos).is_equal(wall)
	assert_int(int(w.active.next_at["cathal"])).is_equal(w.active.now)
	# The ram is on the green above the wall at this hour, so the fresh intent is to flee.
	assert_object(w.active.entities["system_ram"].pos).is_equal(Vector2i(13, 12))
	assert_str(str(w.active.intent_of("cathal")["kind"])).is_equal("flee")


func test_catch_up_never_places_into_walls_or_people() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60 + 10)
	var cathal: Entity = w.active.entities["cathal"]
	var schedule := cathal.get_part("Schedule") as Schedule
	# His noon spot is now a cottage wall, and the spot beside it is taken by the ram.
	schedule.entries[1]["at"] = Vector2i(4, 8)
	assert_bool(w.active.grid.blocks_move(Vector2i(4, 8))).is_true()
	w.active.entities["system_ram"].pos = Vector2i(4, 7)
	w.active.now = (12 * 60 + 30) * Zone.TICKS_PER_TURN
	w.active.catch_up(w.active.now)
	assert_bool(w.active.grid.blocks_move(cathal.pos)).is_false()
	assert_object(cathal.pos).is_not_equal(Vector2i(4, 7))
	assert_int(TileGrid.distance(cathal.pos, Vector2i(4, 8))).is_equal(1)


func test_carried_items_cross_with_the_hero() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60)
	var inv := w.active.hero().get_part("Inventory") as Inventory
	var carried := inv.items.duplicate()
	assert_int(carried.size()).is_equal(7)  # a Breaker's cudgel, buckler, jacket and whetstone, a torch, a waterskin, aetherium
	_put(w, Vector2i(0, 1))
	_ok(w, {"type": "step", "to": Vector2i(-1, 1)})
	for item_id in carried:
		assert_bool(w.active.entities.has(item_id)).is_true()
		assert_object((w.active.entities[item_id] as Entity).pos).is_equal(Zone.CARRIED)
		assert_bool(w.frozen["church_bay"]["zone"]["entities"].any(func(e: Dictionary) -> bool: return str(e["id"]) == item_id)).is_false()
	var throw := w.act({"type": "throw", "item": carried[0], "to": w.active.hero().pos + Vector2i(-2, 0)})
	assert_bool(throw["ok"]).is_true()


func test_entity_ids_unique_across_all_zones() -> void:
	var seen := {}
	for zone_id in Zones.ids():
		var z := Zones.build_zone(zone_id, db, 8 * 60)
		for eid: String in z.entities:
			assert_bool(seen.has(eid)).override_failure_message("%s in %s and %s" % [eid, zone_id, seen.get(eid, "")]).is_false()
			seen[eid] = zone_id
	for zone_id: String in Zones.EDGES:
		for side: String in Zones.EDGES[zone_id]:
			var other := str(Zones.EDGES[zone_id][side])
			assert_bool(Zones.LAYOUTS.has(other)).is_true()
			assert_str(str(Zones.EDGES[other][World.OPPOSITE[side]])).is_equal(zone_id)


## Q6 Task 5: a creature hunting you that stands next to you when you step off an edge comes
## with you (Qud: monsters that are very close follow); one two tiles away stays behind.
func _hp(e: Entity) -> int:
	var total := 0
	for part: BodyPart in (e.get_part("Anatomy") as Anatomy).body.parts.values():
		total += part.hp
	return total


func _hound_at(w: World, at: Vector2i) -> Entity:
	var hound := db.blueprints.spawn("rail_hound", "chaser")
	w.active.add(hound, at)
	w.active.plan_all()
	return hound


func test_adjacent_hunter_follows_you() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60)
	_put(w, Vector2i(0, 1))
	_hound_at(w, Vector2i(1, 1))
	assert_bool(Stealth.hunting(w.active.entities["chaser"], w.active.hero_id)).is_true()
	assert_bool(w.companions_for_crossing(true).has("chaser")).is_true()
	assert_bool(w.companions_for_crossing(false).has("chaser")).is_false()  # never into a boat or onto the map
	var hp := _hp(w.active.hero())
	_ok(w, {"type": "step", "to": Vector2i(-1, 1)})
	assert_str(w.active.id).is_equal("brockley")
	var z := w.active
	assert_bool(z.entities.has("chaser")).is_true()
	assert_bool(TileGrid.is_adjacent(z.entities["chaser"].pos, z.hero().pos)).is_true()
	assert_bool(Stealth.hunting(z.entities["chaser"], z.hero_id)).is_true()
	# It arrives after you: it's your turn, and it hasn't struck yet.
	assert_str(z.current()).is_equal(z.hero_id)
	assert_int(_hp(z.hero())).is_equal(hp)
	assert_bool(Zone.from_dict(w.frozen["church_bay"]["zone"], db).entities.has("chaser")).is_false()


func test_hunter_two_tiles_away_stays() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60)
	_put(w, Vector2i(0, 1))
	_hound_at(w, Vector2i(2, 1))
	assert_bool(Stealth.hunting(w.active.entities["chaser"], w.active.hero_id)).is_true()
	_ok(w, {"type": "step", "to": Vector2i(-1, 1)})
	assert_bool(w.active.entities.has("chaser")).is_false()
	assert_bool(Zone.from_dict(w.frozen["church_bay"]["zone"], db).entities.has("chaser")).is_true()


func test_hunter_and_follower_cross_together() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60)
	_put(w, Vector2i(0, 1))
	var maren := db.blueprints.spawn("islander", "maren")
	assert_bool(w.active.add(maren, Vector2i(1, 1))).is_true()
	(maren.get_part("Brain") as Brain).fears = PackedStringArray()
	(maren.get_part("Brain") as Brain).tags = PackedStringArray()
	(maren.get_part("Brain") as Brain).push_goal({"kind": "follow", "leader": w.active.hero_id})
	_hound_at(w, Vector2i(1, 0))
	_ok(w, {"type": "step", "to": Vector2i(-1, 1)})
	var z := w.active
	assert_str(z.id).is_equal("brockley")
	assert_bool(z.entities.has("maren")).is_true()
	assert_bool(z.entities.has("chaser")).is_true()
	var spots := {}
	for eid in ["maren", "chaser", z.hero_id]:
		spots[(z.entities[eid] as Entity).pos] = true
	assert_int(spots.size()).is_equal(3)  # nobody shares a tile
	assert_str(z.current()).is_equal(z.hero_id)
