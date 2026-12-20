extends GdUnitTestSuite
## Q5 Task 7: hidden things (Qud's hidden objects and searching). You find a hidden thing by
## standing next to it when Dexterity + Ethera reaches its difficulty, or by searching (+2).

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


## The hero (Dexterity 5 + Ethera 4 = 9) at the west end of an open strip; hidden things east.
func _zone(hidden: Dictionary) -> Zone:
	var hero := Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero
	var z := Zone.new()
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(["H.......", "........"]))
	z.hero_data = hero
	z.add(Zone.hero_entity(hero, db), Vector2i(0, 0), true)
	for eid: String in hidden:
		var thing := db.blueprints.spawn("knife", eid)
		Zone.hide_thing(thing, int(hidden[eid]["difficulty"]))
		z.add(thing, hidden[eid]["at"])
	z.plan_all()
	return z


func test_adjacent_reveal_by_threshold() -> void:
	var z := _zone({"easy": {"difficulty": 9, "at": Vector2i(3, 0)}, "hard": {"difficulty": 10, "at": Vector2i(3, 1)}})
	assert_bool(z.is_hidden(z.entities["easy"])).is_true()
	assert_bool(z.at(Vector2i(3, 0)).has("easy")).is_false()  # unseen things aren't on the tile
	assert_str(str(z.act({"type": "pick_up", "item": "easy"})["reason"])).is_equal("nothing_there")
	assert_bool(z.act({"type": "step", "to": Vector2i(1, 0)})["ok"]).is_true()
	assert_bool(z.is_hidden(z.entities["easy"])).is_true()  # still two tiles off
	assert_bool(z.act({"type": "step", "to": Vector2i(2, 0)})["ok"]).is_true()
	assert_bool(z.is_hidden(z.entities["easy"])).is_false()
	assert_bool(z.at(Vector2i(3, 0)).has("easy")).is_true()
	assert_bool(z.is_hidden(z.entities["hard"])).is_true()
	assert_int(z.deeds.of_type("found").size()).is_equal(1)
	# Found stays found, and survives a save.
	var back := Zone.from_dict(JSON.parse_string(JSON.stringify(z.to_dict())), db)
	back.hero_data = z.hero_data
	assert_bool(back.is_hidden(back.entities["easy"])).is_false()
	assert_bool(back.is_hidden(back.entities["hard"])).is_true()


func test_search_adds_two() -> void:
	var z := _zone({"hard": {"difficulty": 11, "at": Vector2i(1, 1)}, "harder": {"difficulty": 12, "at": Vector2i(0, 1)}})
	assert_bool(z.is_hidden(z.entities["hard"])).is_true()
	var before := z.now
	var result := z.act({"type": "search"})
	assert_bool(result["ok"]).is_true()
	assert_bool(z.is_hidden(z.entities["hard"])).is_false()  # 9 + 2 reaches 11
	assert_bool(z.is_hidden(z.entities["harder"])).is_true()
	z.advance()
	assert_int(z.now).is_greater(before)  # searching takes a turn
	# Learning the secret that names a hidden thing finds it too.
	(z.entities["harder"].get_part("Hidden") as Hidden).secret = "harder_cache"
	z.hero_data.secrets["harder_cache"] = {"text": "under the board", "from": "someone"}
	assert_bool(z.is_hidden(z.entities["harder"])).is_false()


func test_hover_senses_unfound() -> void:
	var view: Node = auto_free(load("res://scenes/iso_zone.tscn").instantiate())
	add_child(view)
	view.start("church_bay", 480)
	var zone: Zone = view.zone
	var cache: Entity = zone.entities["boathouse_cache"]
	assert_bool(zone.is_hidden(cache)).is_true()
	zone.hero().pos = Vector2i(31, 15)  # far from it: no hint
	view.hover = cache.pos
	assert_str(view._hover_text()).not_contains("You sense something here.")
	zone.hero().pos = cache.pos + Vector2i(0, 1)  # in the Boathouse doorway
	view.hover = cache.pos
	assert_str(view._hover_text()).contains("You sense something here.")
	assert_str(view._hover_text()).not_contains("Hatchet")
	assert_bool(zone.act({"type": "search"})["ok"]).is_true()
	view.hover = cache.pos
	assert_str(view._hover_text()).not_contains("You sense something here.")
	assert_str(view._hover_text()).contains("Hatchet")
	# The cellar hatch on Ballycastle seafront is found just by walking past it.
	var sea := Zones.build("ballycastle_seafront", zone.hero_data, db)
	assert_bool(sea.is_hidden(sea.entities["cellar_hatch"])).is_true()
	sea.hero().pos = Vector2i(4, 9)  # the shop doorway
	sea.plan_all()
	assert_bool(sea.act({"type": "wait"})["ok"]).is_true()
	assert_bool(sea.is_hidden(sea.entities["cellar_hatch"])).is_false()
