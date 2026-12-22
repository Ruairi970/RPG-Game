extends GdUnitTestSuite
## Q6 gate. Three runs past the East Lighthouse's seal bull, from the same arrival and with no rule
## that names the bull: by fire (an Artificer's lamp oil and torch), by lightning (the hidden storm
## glass fired into the tide pools) and unseen (a Wildcaller sneaking, then luring with the bone
## whistle). Then one opening run through the rest of Q6: each archetype's kit, a chest, a recipe
## from the salt rite, a torch crafted, a wall broken, night falling and a hound that follows you.

const DOOR := Vector2i(20, 8)  # the lighthouse doorway

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _ok(result: Dictionary, what: String) -> void:
	assert_bool(bool(result["ok"])).override_failure_message("%s: %s" % [what, str(result.get("reason", ""))]).is_true()


func _hero(archetype: String) -> Hero:
	var origin := "electrician" if archetype == "artificer" else "butcher"
	return Hero.create(db, "h", "T", origin, "ordinary", PackedStringArray(), "coppervein", archetype)["hero"] as Hero


## Walks from Church Bay off its east edge into the East Lighthouse at noon.
func _arrive(archetype: String) -> World:
	var w := World.new_game(_hero(archetype), db, "church_bay", 12 * 60)
	var bay := w.active
	var h := bay.hero()
	h.pos = Zone.CARRIED
	h.pos = bay.place_near(h, Vector2i(bay.grid.width - 1, 6))
	bay.plan_all()
	_ok(w.act({"type": "step", "to": Vector2i(bay.grid.width, h.pos.y)}), "walk east")
	assert_str(w.active.id).is_equal("east_light")
	return w


func _carried(z: Zone, blueprint: String) -> String:
	for item_id in (z.hero().get_part("Inventory") as Inventory).items:
		if (z.entities[item_id] as Entity).blueprint == blueprint:
			return item_id
	return ""


## Steps along the tiles in order, each beside the last.
func _walk(w: World, tiles: Array) -> void:
	for p: Vector2i in tiles:
		_ok(w.active.act({"type": "step", "to": p}), "step to %s" % p)


func _struck_by_bull(z: Zone) -> bool:
	for d: Dictionary in z.deeds.of_type("enemy_struck"):
		if str(d["actor"]) == "seal_bull":
			return true
	return false


func test_past_the_bull_by_fire() -> void:
	var w := _arrive("artificer")
	var z := w.active
	var bull: Entity = z.entities["seal_bull"]
	z.hero().pos = Vector2i(14, 12)  # 4 tiles west: beyond its 2 tiles of sight
	z.plan_all()
	assert_bool(Stealth.hunting(bull, z.hero_id)).is_false()
	# The flask breaks on it and soaks it in oil; the lit torch lands in the pool.
	_ok(z.act({"type": "throw", "item": _carried(z, "lamp_oil_flask"), "to": bull.pos}), "throw the flask")
	assert_bool(Liquids.is_flammable(z, bull.pos)).is_true()
	var torch := _carried(z, "torch")
	_ok(z.act({"type": "light", "item": torch}), "light the torch")
	_ok(z.act({"type": "throw", "item": torch, "to": bull.pos}), "throw the torch")
	assert_bool(Fire.is_burning(bull)).is_true()
	# Back away while it burns: it is slow.
	var x := 13
	while z.is_alive(bull) and x > 2:
		_ok(z.act({"type": "step", "to": Vector2i(x, 12)}), "back away")
		x -= 1
	assert_bool(z.is_alive(bull)).is_false()
	assert_bool(_struck_by_bull(z)).is_false()
	assert_str(str(z.fallen["seal_bull"]["by"])).is_equal(z.hero_id)  # the fire was yours


func test_past_the_bull_by_lightning() -> void:
	var w := _arrive("wildcaller")
	var z := w.active
	var bull: Entity = z.entities["seal_bull"]
	# The storm glass lies hidden in the lighthouse store; the bull doesn't see the doorway.
	z.hero().pos = Vector2i(21, 7)
	z.plan_all()
	_ok(z.act({"type": "search"}), "search the store")
	_ok(z.act({"type": "pick_up", "item": "lighthouse_storm_glass"}), "take the storm glass")
	# Out in the yard, whistle into the tide pools: it goes to the sound and stands in the water.
	z.hero().pos = Vector2i(23, 10)
	z.plan_all()
	_ok(z.act({"type": "blow", "item": _carried(z, "bone_whistle"), "to": Vector2i(20, 13)}), "blow the whistle")
	var waited := 0
	while z.grid.terrain(bull.pos) != TileGrid.WATER and waited < 10:
		_ok(z.act({"type": "wait"}), "wait")
		waited += 1
	assert_str(z.grid.terrain(bull.pos)).is_equal(TileGrid.WATER)
	var bolt := Lightning.preview(z, z.hero(), "lighthouse_storm_glass", Vector2i(20, 13))
	assert_array(bolt["hits"]).contains_exactly(["seal_bull"])  # you stand on dry ground
	_ok(z.act({"type": "discharge", "item": "lighthouse_storm_glass", "to": Vector2i(20, 13)}), "fire the storm glass")
	# The bolt leaves it on 2; an arrow finishes it before it can reach you.
	_ok(z.act({"type": "wield", "item": _carried(z, "short_bow")}), "take up the bow")
	if (z.held_missile(z.hero()) as MissileWeapon).loaded == "":
		_ok(z.act({"type": "reload"}), "nock an arrow")
	_ok(z.act({"type": "fire", "to": bull.pos}), "shoot")
	assert_bool(z.is_alive(bull)).is_false()
	assert_bool(_struck_by_bull(z)).is_false()


func test_past_the_bull_unseen() -> void:
	var w := _arrive("wildcaller")
	var z := w.active
	var bull: Entity = z.entities["seal_bull"]
	z.hero().pos = Vector2i(15, 10)
	z.plan_all()
	# Walking normally, it would notice you within 2 tiles; sneaking, only beside it.
	assert_int(Stealth.notice_range(z, bull, z.hero(), 0)).is_equal(2)
	assert_int(Stealth.notice_range(z, bull, z.hero(), 1)).is_equal(1)
	_ok(z.act({"type": "sneak"}), "sneak")
	_walk(w, [Vector2i(16, 10), Vector2i(17, 10), Vector2i(18, 10), Vector2i(19, 10)])  # 2 tiles from it
	assert_bool(Stealth.hunting(bull, z.hero_id)).is_false()
	# A whistle across the yard draws it south-west, away from you and the door. (Whistle it
	# past yourself and it walks right beside you and notices you: that is the trap.)
	_ok(z.act({"type": "blow", "item": _carried(z, "bone_whistle"), "to": Vector2i(14, 16)}), "blow the whistle")
	for i in 3:
		_ok(z.act({"type": "wait"}), "wait")
	assert_int(TileGrid.distance(bull.pos, DOOR)).is_greater(TileGrid.distance(Vector2i(18, 12), DOOR))
	_walk(w, [Vector2i(20, 9), DOOR])
	assert_object(z.hero().pos).is_equal(DOOR)
	assert_bool(Stealth.hunting(bull, z.hero_id)).is_false()
	assert_bool(_struck_by_bull(z)).is_false()


func test_q6_opening_run() -> void:
	# 1. Each archetype starts with its own kit.
	var kits := {}
	for a in ["breaker", "wildcaller", "artificer"]:
		kits[a] = Zones.kit_of(a, db)
	assert_array(Array(kits["breaker"]["equipped"])).contains(["cudgel", "buckler"])
	assert_array(Array(kits["wildcaller"]["equipped"])).contains(["short_bow"])
	assert_array(Array(kits["artificer"]["equipped"])).contains(["hatchet"])
	var w := World.new_game(_hero("breaker"), db, "church_bay", 12 * 60)
	var z := w.active
	var h := z.hero()
	# 2. Siobhán's chest in the Boathouse holds rope and a quarry pick.
	var chest: Entity = z.entities["boathouse_chest"]
	h.pos = Zone.CARRIED
	h.pos = z.place_near(h, chest.pos)
	z.plan_all()
	for bp in ["rope", "pick"]:
		var item_id := ""
		for i in (chest.get_part("Inventory") as Inventory).items:
			if (z.entities[i] as Entity).blueprint == bp:
				item_id = i
		_ok(z.act({"type": "take", "container": chest.id, "item": item_id}), "take the " + bp)
	# 3. Cathal shows you how to make a torch in the salt rite (50 of the 50 you start with).
	var cathal: Entity = z.entities["cathal"]
	assert_bool(Rite.begin(w, cathal)).is_true()
	Rite.choose(w, cathal, "rite_teach_recipe")
	assert_bool(Crafting.knows(w.hero_data, db, "torch")).is_true()
	# 4. Take the rope and the cudgel apart for cloth and timber, and make a torch.
	_ok(z.act({"type": "take_apart", "item": _carried(z, "rope")}), "take the rope apart")
	_ok(z.act({"type": "take_apart", "item": _carried(z, "cudgel")}), "take the cudgel apart")
	_ok(z.act({"type": "craft", "recipe": "torch"}), "make a torch")
	assert_int(Crafting.count(z, h, "torch")).is_equal(2)
	# 5. Break a field wall with the pick: two blows.
	_ok(z.act({"type": "wield", "item": _carried(z, "pick")}), "take up the pick")
	var wall := Vector2i(-1, -1)
	for y in z.grid.height:
		for x in z.grid.width:
			var p := Vector2i(x, y)
			if wall.x >= 0 or z.grid.terrain(p) != TileGrid.LOW_WALL:
				continue
			for d in TileGrid.NEIGHBOURS:
				if wall.x < 0 and z.grid.terrain(p + d) == TileGrid.FLOOR and z.blocker(p + d) == "":
					wall = p
					h.pos = p + d
	z.plan_all()
	_ok(z.act({"type": "smash", "to": wall}), "first blow")
	_ok(z.act({"type": "smash", "to": wall}), "second blow")
	assert_str(z.grid.terrain(wall)).is_equal(TileGrid.RUBBLE)
	# 6. Night falls: past 21:00 everyone sees 2 tiles, except by torchlight.
	z.now = 22 * 60 * Zone.TICKS_PER_TURN
	z.advance()
	assert_str(Light.phase(z.minute_of_day())).is_equal("night")
	assert_int(Light.ambient_cap(z.minute_of_day())).is_equal(2)
	# 7. A hound beside you at the edge follows you to Brockley.
	h.pos = Vector2i(0, 1)
	var hound := db.blueprints.spawn("rail_hound", "chaser")
	z.add(hound, Vector2i(1, 1))
	z.plan_all()
	assert_bool(Stealth.hunting(hound, z.hero_id)).is_true()
	_ok(w.act({"type": "step", "to": Vector2i(-1, 1)}), "walk west")
	assert_str(w.active.id).is_equal("brockley")
	assert_bool(w.active.entities.has("chaser")).is_true()
