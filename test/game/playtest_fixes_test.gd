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
