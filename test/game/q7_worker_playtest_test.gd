extends GdUnitTestSuite
## Fixes for what the worker's play-through of the Q7 rework (the real window, 2026-12-24) found on
## screen: taking down a lived-in shelter didn't say who lost their bed, a burn wasn't in the log,
## a scar never showed, talk choices past 9 had no key, a dead survivor could still be saved and
## continued, the hover ran under the key bar, a death during sleep was told after waking, and
## nothing said what woke you.

const VIEW := "res://scenes/iso_zone.tscn"


func _hub() -> Node:
	var view: Node = auto_free(load(VIEW).instantiate())
	add_child(view)
	view.save_path = "user://test_q7_worker_save"
	view.start("brockley", 12 * 60)
	var zone: Zone = view.zone
	for eid: String in zone.entities.keys():
		var e: Entity = zone.entities[eid]
		if e.blueprint == "stone_warden":
			zone.entities.erase(eid)
		elif e.has_part("Sanctuary"):
			(e.get_part("Sanctuary") as Sanctuary).claimed_by = zone.hero_id
	zone.hero().pos = Vector2i(17, 12)
	zone.plan_all()
	return view


func _key(view: Node, code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	view._unhandled_input(ev)


func test_taking_down_a_lived_in_shelter_says_who_lost_their_bed() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	var hut := Buildings.raise(zone, zone.hero_id, "shelter", Vector2i(18, 12))
	var cathal: Entity = Zones.build_zone("church_bay", zone.db).entities["cathal"]
	zone.add(cathal, zone.place_near(cathal, Vector2i(17, 13)))
	(hut.get_part("Building") as Building).residents.append("cathal")
	view.mode = "attack"
	view._click(Vector2i(18, 12))
	assert_str("\n".join(view.log_lines)).contains("Cathal loses their bed and comes with you again")


func test_a_burn_is_told_in_the_log() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	var t := Fire.temperature(zone.hero())
	t.temperature = t.flame_point + 10
	view._do({"type": "wait"})
	assert_str("\n".join(view.log_lines)).contains("You burn for")


func test_a_scar_shows_on_the_body() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	(zone.hero().get_part("Anatomy") as Anatomy).body.part("leg_l").wounds.append("scar")
	assert_str(view._status_text()).contains("leg l 4/4 (scarred)")
	view.hover = zone.hero().pos
	assert_str(view._hover_text()).contains("scarred")


func test_zero_picks_the_tenth_choice() -> void:
	var view := _hub()
	TestKit.hand(view.zone, ["timber", "cloth", "scrap_iron", "leather", "rope", "torch"])
	view.pack_open = true
	view.pack_item = ""
	view._refresh()
	var lines: Array = view._panel_lines()["lines"]
	assert_int(lines.size()).is_greater_equal(10)
	assert_bool(lines[9].has("open")).is_true()
	_key(view, KEY_0)
	assert_str(view.pack_item).is_equal(str(lines[9]["open"]))


func test_a_dead_survivor_is_not_saved() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	assert_int(view.save_game(view.save_path)).is_equal(OK)
	(zone.hero().get_part("Anatomy") as Anatomy).body.part("head").hp = 0
	(zone.hero().get_part("Anatomy") as Anatomy).body.part("torso").hp = 0
	assert_bool(zone.is_alive(zone.hero())).is_false()
	_key(view, KEY_F5)
	assert_str(view.log_lines[-1]).contains("Can't save")
	assert_int(view.save_game(view.save_path)).is_not_equal(OK)


func test_the_hover_fits_above_the_key_bar() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	var cathal: Entity = Zones.build_zone("church_bay", zone.db).entities["cathal"]
	zone.add(cathal, Vector2i(17, 13))
	var brain := cathal.get_part("Brain") as Brain
	for i in 8:  # a long history with you, as Siobhán had in the play-through
		brain.add_opinion("other_%d" % i, -5, "someone hurt them, time %d" % i, zone.now + 100000)
		brain.add_opinion(zone.hero_id, 5, "you shared salt and water with them, time %d" % i, zone.now + 100000)
	view.hover = Vector2i(17, 13)
	view._refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	var panel: Control = view._ui_hover.get_parent()
	assert_float(panel.position.y + panel.size.y).is_less_equal(626.0)


func test_a_death_is_told_before_waking() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	var start: int = zone.deeds.entries.size()
	zone.deeds.record("killed", zone.turn(), {"actor": "x", "target": "cathal"})
	zone.deeds.record("enemy_struck", zone.turn(), {"actor": "x", "target": "cathal", "damage": 3, "part": "head", "pens": 1})
	zone.deeds.record("slept", zone.turn(), {"actor": zone.hero_id, "turns": 60, "woke": "healed", "by": ""})
	zone.entities["cathal"] = Zones.build_zone("church_bay", zone.db).entities["cathal"]
	var n: int = view.log_lines.size()
	view._report(zone, start)
	var told: Array = Array(view.log_lines.slice(n))
	var fell := told.find(told.filter(func(l: String) -> bool: return l.contains("falls"))[0])
	var woke := told.find(told.filter(func(l: String) -> bool: return l.contains("You sleep"))[0])
	assert_int(fell).is_less(woke)


func test_waking_names_what_you_saw() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	var start: int = zone.deeds.entries.size()
	var ram := zone.db.blueprints.spawn("system_ram", "test_ram")
	zone.add(ram, Vector2i(12, 12))
	assert_bool(zone.entities.has("test_ram")).is_true()
	zone.deeds.record("slept", zone.turn(), {"actor": zone.hero_id, "turns": 30, "woke": "hostile_in_sight", "by": "test_ram"})
	view._report(zone, start)
	assert_str(view.log_lines[-1]).contains("System ram")
