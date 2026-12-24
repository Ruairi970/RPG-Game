extends GdUnitTestSuite
## Q8.1 gate (docs/design/milestones.md: "two survivors from the same start reach different classes
## through play"). Every path entry here comes from an action the hero takes in a zone; the test
## sets the scene (who stands where, how hurt they are, what lies in the pack) but never writes
## the path itself.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(archetype: String) -> Hero:
	var origin := "butcher" if archetype == "breaker" else "electrician"
	return Hero.create(db, "h", "T", origin, "ordinary", PackedStringArray(), "coppervein", archetype)["hero"] as Hero


## Hero at H; at each letter a creature: r a System ram, d a rail hound (ids foe0, foe1, ...).
func _arena(rows: Array, hero: Hero) -> Zone:
	var z := Zone.new()
	z.id = "arena"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.now = 12 * 60 * Zone.TICKS_PER_TURN
	z.add(Zone.hero_entity(hero, db), z.grid.markers["H"][0], true)
	z.attach_hero(hero)
	var i := 0
	for mark: String in ["r", "d"]:
		for at: Vector2i in z.grid.markers.get(mark, []):
			z.add(db.blueprints.spawn("system_ram" if mark == "r" else "rail_hound", "foe%d" % i), at)
			i += 1
	return z


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func _weak(z: Zone, eid: String) -> void:
	(z.entities[eid].get_part("Anatomy") as Anatomy).body.part("torso").hp = 1


func _offered(hero: Hero) -> PackedStringArray:
	hero.gain_xp(maxi(0, 4 * Hero.XP_PER_LEVEL - hero.xp), db)
	assert_bool(hero.at_class_gate()).is_true()
	var out := PackedStringArray()
	for o: Dictionary in hero.class_offers(db):
		if bool(o["eligible"]):
			out.append(str(o["id"]))
	return out


func test_two_wildcallers_from_one_start_are_offered_different_classes() -> void:
	# The caster finishes a ram and a hound with Mark.
	var caster := _hero("wildcaller")
	var z := _arena(["H...r", ".....", "....d"], caster)
	_weak(z, "foe0")
	_weak(z, "foe1")
	_ok(z, {"type": "mark", "target": "foe0"})
	_ok(z, {"type": "mark", "target": "foe1"})
	# The other finishes the same two with plain blows.
	var fighter := _hero("wildcaller")
	var y := _arena(["rHd"], fighter)
	_weak(y, "foe0")
	_weak(y, "foe1")
	_ok(y, {"type": "strike", "target": "foe0", "part": "torso"})
	_ok(y, {"type": "strike", "target": "foe1", "part": "torso"})
	assert_array(Array(_offered(caster))).contains_exactly_in_any_order(["rootbinder", "stormcaller"])
	assert_array(Array(_offered(fighter))).contains_exactly(["rootbinder"])


func test_a_breaker_who_steps_out_of_two_shown_blows_is_offered_wake_duelist() -> void:
	var breaker := _hero("breaker")
	var z := _arena([".....", ".rH..", ".....", "....."], breaker)
	z.plan_all()
	_ok(z, {"type": "wait"})  # the ram shows its blow
	_ok(z, {"type": "step", "to": Vector2i(3, 1)})
	# A second creature: a hound comes beside the hero and shows its bite.
	var hound := db.blueprints.spawn("rail_hound", "foe_hound")
	z.add(hound, z.place_near(hound, z.hero().pos + Vector2i(0, 1)))
	z.plan_all()
	for i in 4:
		var it := z.intent_of("foe_hound")
		if bool(it.get("ready", false)) and str(it.get("kind", "")) == "melee" and TileGrid.is_adjacent(hound.pos, z.hero().pos):
			break
		_ok(z, {"type": "wait"})
	var away := Vector2i(4, 3) if z.hero().pos != Vector2i(4, 3) else Vector2i(4, 0)
	for p: Vector2i in [z.hero().pos + Vector2i(1, -1), z.hero().pos + Vector2i(1, 1), z.hero().pos + Vector2i(1, 0)]:
		if z.grid.in_bounds(p) and z.blocker(p) == "" and not TileGrid.is_adjacent(p, hound.pos):
			away = p
			break
	_ok(z, {"type": "step", "to": away})
	var spoilers := {}
	for d: Dictionary in z.deeds.of_type("spoiled"):
		spoilers[str(d["target"])] = true
	assert_int(spoilers.size()).override_failure_message(str(z.deeds.of_type("spoiled"))).is_equal(2)
	assert_bool(_offered(breaker).has("wake_duelist")).is_true()


func test_an_artificer_who_makes_two_things_and_a_mod_is_offered_glasswright() -> void:
	var maker := _hero("artificer")
	var z := _arena(["H..."], maker)
	for r in ["torch", "arrows", "sharp"]:
		if not maker.recipes.has(r):
			maker.recipes.append(r)
	for bp in ["cloth", "timber", "timber", "scrap_iron", "scrap_iron", "hatchet"]:
		var item := db.blueprints.spawn(bp, "pack_%s_%d" % [bp, z.entities.size()])
		z.give(z.hero(), item)
	_ok(z, {"type": "craft", "recipe": "torch"})
	_ok(z, {"type": "craft", "recipe": "arrows"})
	var blade := ""
	for item_id in (z.hero().get_part("Inventory") as Inventory).items:
		var w := (z.entities[item_id] as Entity).get_part("MeleeWeapon") as MeleeWeapon
		if w != null and ["blade", "long_blade", "axe", "spear"].has(w.weapon_class):
			blade = item_id
	assert_str(blade).is_not_empty()
	_ok(z, {"type": "mod", "mod": "sharp", "item": blade})
	assert_array(Array(_offered(maker))).contains_exactly_in_any_order(["lampwright", "glasswright"])
