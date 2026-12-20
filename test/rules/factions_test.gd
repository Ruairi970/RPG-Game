extends GdUnitTestSuite
## Bones 2, Task 4: reputation with factions, opinions with reasons, and the remembered dead.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


## A small zone: the hero, the islanders named by `people` (marker -> id), nothing else.
func _zone(rows: Array, people: Dictionary) -> Zone:
	var z := Zone.new()
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.hero_data = _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	for mark: String in people:
		z.add(db.blueprints.spawn("islander", str(people[mark])), z.grid.markers[mark][0])
	z.plan_all()
	return z


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func test_striking_cathal_angers_him_and_shifts_islanders() -> void:
	var z := _zone(["Hc....s"], {"c": "cathal", "s": "siobhan"})
	var cathal: Entity = z.entities["cathal"]
	var siobhan: Entity = z.entities["siobhan"]
	assert_int(Factions.feeling(z, siobhan, z.hero())).is_equal(0)
	_ok(z, {"type": "strike", "target": "cathal", "part": "torso"})
	assert_int(Factions.feeling(z, cathal, z.hero())).is_equal(-100)
	assert_bool(Factions.hostile(z, cathal, z.hero())).is_true()
	assert_int(z.hero_data.reputation_with("islanders")).is_equal(-50)
	# Siobhán saw it: wary of you now, but not hostile.
	assert_int(Factions.feeling(z, siobhan, z.hero())).is_equal(-50 / 6 - 25)
	assert_bool(Factions.hostile(z, siobhan, z.hero())).is_false()
	# Hitting someone who is already fighting you costs no more standing.
	_ok(z, {"type": "strike", "target": "cathal", "part": "arm_l"})
	assert_int(z.hero_data.reputation_with("islanders")).is_equal(-50)


func test_striking_a_beast_costs_no_standing() -> void:
	# Beasts are not a faction you have standing with, so striking the ram costs nothing.
	var z := _zone(["Hr...."], {})
	z.add(db.blueprints.spawn("system_ram", "ram"), Vector2i(1, 0))
	_ok(z, {"type": "strike", "target": "ram", "part": "torso"})
	assert_int(z.hero_data.reputation_with("beasts")).is_equal(0)
	assert_bool(z.hero_data.reputation.is_empty()).is_true()


func test_opinions_expire_after_seven_days() -> void:
	var z := _zone(["Hc...."], {"c": "cathal"})
	var cathal: Entity = z.entities["cathal"]
	var brain := cathal.get_part("Brain") as Brain
	brain.add_opinion(z.hero_id, -40, "you took his catch", z.now + Brain.OPINION_DAYS * Zone.TURNS_PER_DAY * Zone.TICKS_PER_TURN)
	assert_int(brain.opinion_of(z.hero_id, z.now)).is_equal(-40)
	assert_int(brain.opinion_of(z.hero_id, z.now + 7 * Zone.TURNS_PER_DAY * Zone.TICKS_PER_TURN - 1)).is_equal(-40)
	assert_int(brain.opinion_of(z.hero_id, z.now + 7 * Zone.TURNS_PER_DAY * Zone.TICKS_PER_TURN)).is_equal(0)
	brain.add_opinion(z.hero_id, 30, "you mended the boat", -1)
	assert_int(brain.opinion_of(z.hero_id, z.now + 100 * Zone.TURNS_PER_DAY * Zone.TICKS_PER_TURN)).is_equal(30)


func test_killing_an_islander_costs_150_and_is_remembered_across_zones() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60 + 30)
	var cathal: Entity = w.active.entities["cathal"]
	var h := w.active.hero()
	h.pos = cathal.pos + Vector2i(1, 0)
	w.active.plan_all()
	var guard := 0
	while w.active.is_alive(cathal) and guard < 40:
		guard += 1
		if TileGrid.is_adjacent(h.pos, cathal.pos):
			w.act({"type": "strike", "target": "cathal", "part": "head"})
		else:
			w.act({"type": "wait"})
	assert_bool(w.active.is_alive(cathal)).is_false()
	assert_int(w.hero_data.reputation_with("islanders")).is_equal(-50 - 150)
	assert_bool(w.dead.has("cathal")).is_true()
	assert_str(str(w.dead["cathal"]["name"])).is_equal("Cathal")
	assert_str(str(w.dead["cathal"]["by"])).is_equal(w.active.hero_id)
	assert_str(str(w.dead["cathal"]["zone"])).is_equal("church_bay")
	# Walk to Brockley, save, load: the world still remembers.
	w.active.hero().pos = Vector2i(0, 1)
	w.active.plan_all()
	assert_bool(w.act({"type": "step", "to": Vector2i(-1, 1)})["ok"]).is_true()
	var back := World.from_dict(JSON.parse_string(JSON.stringify(w.to_dict())), db, Hero.from_dict(JSON.parse_string(JSON.stringify(w.hero_data.to_dict()))))
	assert_bool(back.dead.has("cathal")).is_true()
	assert_int(back.hero_data.reputation_with("islanders")).is_equal(-200)


func test_feeling_reasons_are_listed() -> void:
	var z := _zone(["Hc....s"], {"c": "cathal", "s": "siobhan"})
	(z.entities["cathal"].get_part("Render") as Render).name = "Cathal"
	_ok(z, {"type": "strike", "target": "cathal", "part": "torso"})
	var why := "\n".join(Factions.reasons(z, z.entities["siobhan"], z.hero()))
	assert_str(why).contains("Islanders: -50 (you struck Cathal)")
	assert_str(why).contains("-25: you attacked Cathal (7 days left)")
	var his := "\n".join(Factions.reasons(z, z.entities["cathal"], z.hero()))
	assert_str(his).contains("-100: you hurt them (7 days left)")
