extends GdUnitTestSuite
## Fixes for what the Q6 play-through (an agent playing the real window, 2026-12-23) found:
## a save could not be resumed, the screen's text panels swallowed clicks, burnt-out torches and
## filled flasks did not say so, deaths were told before the blow, and gossip showed a raw id.

const VIEW := "res://scenes/iso_zone.tscn"
const CREATION := "res://scenes/creation.tscn"


func _view(zone_id := "church_bay", minute := 12 * 60) -> Node:
	var view: Node = auto_free(load(VIEW).instantiate())
	add_child(view)
	view.start(zone_id, minute)
	return view


func _pack_texts(view: Node) -> Array:
	view.pack_open = true
	view.pack_item = ""
	return (view._panel_lines()["lines"] as Array).map(func(l: Dictionary) -> String: return str(l["text"]))


## Every Control under `root` except `keep` and what it holds, whose mouse_filter stops clicks.
func _blockers(root: Node, keep: Node) -> Array:
	var out: Array = []
	for child in root.get_children():
		if child == keep:
			continue
		if child is Control and (child as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			out.append(child.get_path())
		out.append_array(_blockers(child, keep))
	return out


func test_creation_offers_to_continue_a_saved_game() -> void:
	var folder := "user://test_continue_save"
	var view := _view()
	(view.hero as Hero).display_name = "Saoirse"
	assert_int(view.save_game(folder)).is_equal(OK)
	var screen: Node = auto_free(load(CREATION).instantiate())
	screen.save_path = folder
	add_child(screen)
	assert_bool(screen.continue_button().visible).is_true()
	var resumed: Node = auto_free(screen.continue_game())
	assert_object(resumed).is_not_null()
	assert_str((resumed.hero as Hero).display_name).is_equal("Saoirse")
	assert_str((resumed.zone as Zone).id).is_equal("church_bay")
	var empty: Node = auto_free(load(CREATION).instantiate())
	empty.save_path = "user://test_no_save_at_all"
	add_child(empty)
	assert_bool(empty.continue_button().visible).is_false()


func test_the_game_says_how_to_save_and_saves_on_quit() -> void:
	var folder := "user://test_quit_save"
	var view := _view()
	view.save_path = folder
	assert_str(view._actions_text()).contains("[F5] save")
	view._notification(NOTIFICATION_WM_CLOSE_REQUEST)
	assert_bool(SaveStore.load_world(folder, view.db)["ok"]).is_true()


func test_text_panels_let_clicks_through_to_the_map() -> void:
	var view := _view()
	assert_array(_blockers(view, view._ui_panel)).is_empty()
	var screen: Node = auto_free(load(CREATION).instantiate())
	add_child(screen)
	for label: Label in [screen._title, screen._help, screen._detail, screen._page, screen._why]:
		assert_int((label.get_parent() as Control).mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_a_burnt_out_torch_says_so() -> void:
	var view := _view()
	var ids := TestKit.hand(view.zone, ["torch", "torch"])
	((view.zone as Zone).entities[ids[0]] as Entity).get_part("LightSource").turns_left = 0
	var texts := _pack_texts(view)
	assert_bool(texts.has("Torch (burnt out)")).is_true()


func test_filling_says_what_went_in_and_flasks_show_their_contents() -> void:
	var view := _view()
	var zone: Zone = view.zone
	var ids := TestKit.hand(zone, ["lamp_oil_flask", "lamp_oil_flask"])
	var flask: Entity = zone.entities[ids[0]]
	(flask.get_part("LiquidContainer") as LiquidContainer).drams = 0
	var spot := zone.hero().pos
	Liquids.pour(zone, spot, "water", 20)
	view._do({"type": "fill", "item": ids[0], "from": spot})
	assert_str("\n".join(view.log_lines)).contains("You fill the flask of lamp oil with water (20 drams).")
	var texts := _pack_texts(view)
	assert_bool(texts.has("Flask of lamp oil (water, 20 of 32 drams)")).is_true()
	assert_bool(texts.has("Flask of lamp oil (lamp oil, 32 of 32 drams)")).is_true()


func test_a_death_is_told_after_the_blow_that_caused_it() -> void:
	var view := _view()
	var zone: Zone = view.zone
	var before := zone.deeds.entries.size()
	# The rules record the death inside the blow, so "killed" lands before "hero_struck".
	zone.deeds.record("killed", zone.turn(), {"actor": zone.hero_id, "target": "system_ram"})
	zone.deeds.record("hero_struck", zone.turn(), {"actor": zone.hero_id, "target": "system_ram", "part": "torso", "damage": 5, "pens": 1})
	view._report(zone, before)
	var log := "\n".join(view.log_lines)
	assert_int(log.find("You hit")).is_less(log.find("falls"))


func test_gossip_names_a_killer_who_has_died_too() -> void:
	var view := _view()
	var w: World = view.world
	var zone: Zone = w.active
	var ram_name := zone.name_of("system_ram")
	zone.fallen["cathal"] = {"name": "Cathal", "by": "system_ram", "zone": "church_bay", "turn": 1}
	zone.fallen["system_ram"] = {"name": ram_name, "by": zone.hero_id, "zone": "church_bay", "turn": 2}
	zone.entities.erase("system_ram")
	var told: String = Rite._gossip(w)["dead:cathal"]
	assert_bool(told.contains("system_ram")).is_false()
	assert_str(told).contains("killed by %s" % ram_name)


func _key(view: Node, code: Key, shift := false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	ev.shift_pressed = shift
	view._unhandled_input(ev)


## Arrow keys and the number pad step the way the screen shows: Up is up the screen.
func test_arrow_keys_and_the_number_pad_step() -> void:
	var view := _view("brockley")
	var zone: Zone = view.zone
	var h := zone.hero()
	var stepped := 0
	var moves := {KEY_UP: Vector2i(-1, -1), KEY_KP_9: Vector2i(0, -1), KEY_DOWN: Vector2i(1, 1), KEY_KP_1: Vector2i(0, 1)}
	for code: Key in moves:
		var from := h.pos
		var to: Vector2i = from + moves[code]
		if not zone.grid.can_step(from, to) or zone.blocker(to) != "":
			continue
		_key(view, code)
		assert_that(h.pos).is_equal(to)
		stepped += 1
	assert_int(stepped).is_greater(1)


## The same line twice in a row folds into one, with a count.
func test_repeated_log_lines_fold() -> void:
	var view := _view()
	var n: int = view.log_lines.size()
	view._say("Can't: you can't step there.")
	view._say("Can't: you can't step there.")
	view._say("Can't: you can't step there.")
	assert_int(view.log_lines.size()).is_equal(n + 1)
	assert_str(view.log_lines[n]).is_equal("Can't: you can't step there. (x3)")


## Shift+Space waits up to an hour, and stops as soon as a hostile is in sight.
func test_shift_space_waits_until_something_happens() -> void:
	var view := _view("brockley")
	var zone: Zone = view.zone
	for eid: String in zone.actors():
		if eid != zone.hero_id and Factions.hostile(zone, zone.entities[eid], zone.hero()):
			zone.entities.erase(eid)
	var t0 := zone.minute_of_day()
	_key(view, KEY_SPACE, true)
	assert_int(zone.minute_of_day() - t0).is_between(50, 70)
	var view2 := _view()
	var z2: Zone = view2.zone
	var ram: Entity = z2.entities["system_ram"]
	z2.hero().pos = z2.place_near(z2.hero(), ram.pos + Vector2i(-3, 0))
	z2.plan_all()
	var t1 := z2.minute_of_day()
	_key(view2, KEY_SPACE, true)
	assert_int(z2.minute_of_day() - t1).is_less(5)


## Q7 (reworked for Ruairi 2026-12-24): K opens the build panel at a heart you claimed; pointing
## shows where the whole footprint would stand, green where it fits; R turns it; clicking builds;
## its walls and doorway show on the ground; Ctrl+Space sleeps anywhere until healed.
func test_build_and_sleep_from_the_screen() -> void:
	var view := _view("brockley")
	var zone: Zone = view.zone
	for eid: String in zone.entities.keys():
		var e: Entity = zone.entities[eid]
		if e.blueprint == "stone_warden":
			zone.entities.erase(eid)
		elif e.has_part("Sanctuary"):
			(e.get_part("Sanctuary") as Sanctuary).claimed_by = zone.hero_id
	zone.hero().pos = Vector2i(17, 12)
	zone.plan_all()
	TestKit.hand(zone, ["timber", "timber", "timber", "timber", "timber", "timber", "cloth", "cloth"])
	view.build_key()
	var texts: Array = (view._panel_lines()["lines"] as Array).map(func(l: Dictionary) -> String: return str(l["text"]))
	var at := texts.find(texts.filter(func(t: String) -> bool: return t.begins_with("Shelter"))[0])
	assert_str(str(texts[at])).contains("4 by 4")
	view._pick(at)
	assert_str(view.mode).is_equal("build")
	var spot := Vector2i(18, 12)  # the hut's top-left corner, beside you
	view.hover = spot
	assert_str(view._hover_text()).contains("Shelter here: costs 6 timber, 2 cloth")
	assert_str(view._hover_text()).contains("R turns it")
	_key(view, KEY_R)
	assert_int(view.build_turn).is_equal(1)
	assert_str(view.mode).is_equal("build")
	_key(view, KEY_R)
	_key(view, KEY_R)
	_key(view, KEY_R)
	assert_int(view.build_turn).is_equal(0)
	view._click(spot)
	var shelter := Buildings.at(zone, spot)
	assert_object(shelter).is_not_null()
	assert_str(view.mode).is_equal("")
	assert_str(zone.grid.terrain(spot)).is_equal(TileGrid.TIMBER_WALL)
	view.hover = spot
	assert_str(view._hover_text()).contains("Timber wall")
	assert_str(view._hover_text()).contains("Beds: 2 of 2 free")
	# Hurt, and nothing hostile about: Ctrl+Space sleeps where you stand until healed.
	(zone.hero().get_part("Anatomy") as Anatomy).body.part("torso").hp = 4
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.pressed = true
	ev.ctrl_pressed = true
	view._unhandled_input(ev)
	var torso := (zone.hero().get_part("Anatomy") as Anatomy).body.part("torso")
	assert_int(torso.hp).is_equal(torso.max_hp)
	assert_str("\n".join(view.log_lines)).contains("wake healed")


## Q7 review: salvage lying beside you comes apart from the pack, and your own stockpile does not
## warn you about theft.
func _claimed_brockley() -> Node:
	var view := _view("brockley")
	var zone: Zone = view.zone
	for eid: String in zone.entities.keys():
		var e: Entity = zone.entities[eid]
		if e.blueprint == "stone_warden":
			zone.entities.erase(eid)
		elif e.has_part("Sanctuary"):
			(e.get_part("Sanctuary") as Sanctuary).claimed_by = zone.hero_id
	zone.plan_all()
	return view


func test_salvage_beside_you_comes_apart_from_the_pack() -> void:
	var view := _claimed_brockley()
	var zone: Zone = view.zone
	var fence: Entity = zone.entities["brockley_fence"]
	zone.hero().pos = zone.place_near(zone.hero(), fence.pos + Vector2i(-1, 0))
	var gets := Crafting.yield_of(zone, zone.hero(), "brockley_fence")
	var had := Crafting.count(zone, zone.hero(), "timber")
	var texts := _pack_texts(view)
	var at := texts.find("Take apart the broken fence beside you (%s)" % view._needs_words(gets))
	assert_int(at).is_greater_equal(0)
	view._pick(at)
	assert_bool(zone.entities.has("brockley_fence")).is_false()
	assert_int(Crafting.count(zone, zone.hero(), "timber")).is_equal(had + int(gets["timber"]))


func test_your_own_stockpile_does_not_warn_of_theft() -> void:
	var view := _claimed_brockley()
	var zone: Zone = view.zone
	var pile := TestKit.raise_near(zone, "stockpile", zone.hero().pos)
	zone.hero().pos = TestKit.beside(zone, pile)
	zone.plan_all()
	zone.give(pile, db_spawn(zone, "rope"))
	var lines := _pack_texts(view).filter(func(t: String) -> bool: return t.begins_with("Take the rope"))
	assert_int(lines.size()).is_equal(1)
	assert_bool(str(lines[0]).contains("theft")).is_false()


func db_spawn(zone: Zone, bp: String) -> Entity:
	return zone.db.blueprints.spawn(bp, "test_%s_%d" % [bp, zone.entities.size()])
