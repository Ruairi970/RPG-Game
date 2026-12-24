extends GdUnitTestSuite
## Generated histories on screen (docs/plans/histories.md, task 7): a new world seed each game,
## reading a carved stone from a click, the relic's story when you pick it up, and the journal (J).

const VIEW := "res://scenes/iso_zone.tscn"


func _view(zone_id: String, seed_value := 0) -> Node:
	var view: Node = auto_free(load(VIEW).instantiate())
	add_child(view)
	view.save_path = "user://test_histories_save"
	view.world_seed = seed_value
	view.start(zone_id, 12 * 60)
	return view


func _key(view: Node, code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	view._unhandled_input(ev)


func _beside(view: Node, eid: String) -> Entity:
	var zone: Zone = view.zone
	var thing: Entity = zone.entities[eid]
	var h := zone.hero()
	h.pos = Zone.CARRIED
	h.pos = zone.place_near(h, thing.pos)
	zone.plan_all()
	return thing


func test_each_new_game_gets_its_own_seed_unless_one_is_given() -> void:
	var a := _view("brockley")
	var b := _view("brockley")
	assert_int(a.streams.master_seed).is_not_equal(b.streams.master_seed)
	assert_int(a.world.history.seed_value).is_equal(a.streams.master_seed)
	var c := _view("brockley", 77)
	assert_int(c.world.history.seed_value).is_equal(77)


func test_clicking_a_carved_stone_reads_it_into_the_log() -> void:
	var view := _view("brockley", 5)
	var stone := _beside(view, "brockley_carving")
	view._click(stone.pos)
	var e: Dictionary = view.world.history.carvings_of(Lore.people_of(view.world.history, stone))[0]
	assert_str("\n".join(view.log_lines)).contains(str(e["carving"]))


func test_a_stone_with_nothing_new_says_so() -> void:
	var view := _view("brockley", 5)
	var stone := _beside(view, "brockley_carving")
	for e: Dictionary in view.world.history.carvings_of(Lore.people_of(view.world.history, stone)):
		view.hero.secrets[Lore.secret_id(e, "carving")] = {"text": "", "from": ""}
	view._click(stone.pos)
	assert_str(view.log_lines[-1]).contains("nothing you haven't read")


func test_picking_up_the_relic_tells_its_story() -> void:
	var view := _view("east_light", 5)
	var relic: Entity = view.zone.entities["east_light_relic"]
	(relic.get_part("Hidden") as Hidden).found = true
	_beside(view, "east_light_relic")
	view._click(relic.pos)
	var made: Dictionary = view.world.history.event(str(view.world.history.artifacts[view.world.history.relic()]["made"]))
	assert_str("\n".join(view.log_lines)).contains(str(made["chronicle"]))


func test_the_journal_lists_what_you_know_oldest_first_with_the_seed() -> void:
	var view := _view("brockley", 5)
	var h: History = view.world.history
	var late: Dictionary = h.events[-1]
	var early: Dictionary = h.events[0]
	view.hero.secrets[Lore.secret_id(late, "chronicle")] = {"text": Lore.fragment(h, late, "chronicle"), "from": ""}
	view.hero.secrets[Lore.secret_id(early, "carving")] = {"text": Lore.fragment(h, early, "carving"), "from": ""}
	_key(view, KEY_J)
	assert_bool(view.journal_open).is_true()
	var text := str(view._panel_lines()["text"])
	assert_int(text.find(str(early["carving"]))).is_less(text.find(str(late["chronicle"])))
	assert_str(text).contains("seed 5")
	_key(view, KEY_J)
	assert_bool(view.journal_open).is_false()


func test_the_key_bar_names_the_journal() -> void:
	var view := _view("brockley", 5)
	assert_str(view._actions_text()).contains("[J] journal")


## Seen in the captures: the relic's name, a proper noun, was lowercased ("You find a yuychuiy").
func test_the_relic_keeps_its_capital_when_found_and_picked_up() -> void:
	var view := _view("east_light", 5)
	var relic: Entity = view.zone.entities["east_light_relic"]
	var name := (relic.get_part("Render") as Render).name
	_beside(view, "east_light_relic")
	for i in 4:
		view._do({"type": "search"})
	view._click(relic.pos)
	var text := "\n".join(view.log_lines)
	assert_str(text).contains("You find %s" % name)
	assert_str(text).contains("You pick up %s" % name)


## Seen in the captures: the end of the old world's chronicle began a sentence in lower case.
func test_the_integration_chronicle_starts_with_a_capital() -> void:
	var view := _view("brockley", 5)
	var e: Dictionary = view.world.history.events[-1]
	assert_str(str(e["chronicle"])).contains(". The ")



## Play-through: a search that finds nothing said nothing.
func test_a_search_that_finds_nothing_says_so() -> void:
	var view := _view("brockley", 5)
	view.zone.hero().pos = view.zone.place_near(view.zone.hero(), Vector2i(20, 15))
	view._do({"type": "search"})
	assert_str(view.log_lines[-1]).contains("find nothing")


## Play-through: at the class gate the line read "XP 1425 (next level at 500)".
func test_the_xp_line_says_when_levels_wait_for_a_class() -> void:
	var view := _view("brockley", 5)
	view.hero.gain_xp(1400, view.db)
	assert_bool(view.hero.at_class_gate()).is_true()
	assert_str(view._status_text()).contains("held at level")


## Play-through: with the salt rite open, the arrow keys walked the hero away mid-talk.
func test_arrow_keys_do_not_walk_while_someone_is_talking() -> void:
	var view := _view("church_bay", 5)
	var npc: Entity = view.zone.entities["cathal"]
	var h: Entity = view.zone.hero()
	h.pos = Zone.CARRIED
	h.pos = view.zone.place_near(h, npc.pos)
	view.zone.plan_all()
	# Find a key that walks the hero when nobody is talking, and step back.
	var walk := -1
	for key in [KEY_DOWN, KEY_UP, KEY_LEFT, KEY_RIGHT, KEY_KP_1, KEY_KP_3, KEY_KP_7, KEY_KP_9]:
		var from: Vector2i = view.zone.hero().pos
		view._step_key(key)
		_key(view, KEY_ESCAPE)  # a key toward Cathal opens a talk instead; close it
		if view.zone.hero().pos != from:
			walk = key
			view.zone.hero().pos = from
			break
	assert_int(walk).is_not_equal(-1)
	view._open_talk("cathal")
	assert_bool(view.talk_view.is_empty()).is_false()
	var at: Vector2i = view.zone.hero().pos
	view._step_key(walk)
	assert_that(view.zone.hero().pos).is_equal(at)
	assert_bool(view.talk_view.is_empty()).is_false()
