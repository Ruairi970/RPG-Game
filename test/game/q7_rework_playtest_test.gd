extends GdUnitTestSuite
## Fixes for what the play-through of the Q7 rework (the real window, 2026-12-24) found on screen:
## the hover text went stale when the camera followed you, the build panel ran off the screen, a
## wall of the shelter described its bunk, and the forge said its glow rule twice.

const VIEW := "res://scenes/iso_zone.tscn"


func _hub() -> Node:
	var view: Node = auto_free(load(VIEW).instantiate())
	add_child(view)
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


func test_the_hover_follows_the_pointer_when_the_camera_moves() -> void:
	var view := _hub()
	var at := Vector2(700, 400)
	var move := InputEventMouseMotion.new()
	move.position = at
	view._unhandled_input(move)
	var before: Vector2i = view.hover
	var key := InputEventKey.new()
	key.keycode = KEY_KP_9  # a step north-east on the grid; the camera follows
	key.pressed = true
	var from: Vector2i = view.zone.hero().pos
	view._unhandled_input(key)
	assert_that(view.zone.hero().pos).is_not_equal(from)
	assert_that(view.hover).is_not_equal(before)
	assert_that(view.hover).is_equal(view._tile_under(at))


func test_the_build_panel_fits_above_the_key_bar() -> void:
	var view := _hub()
	view.build_key()
	view._refresh()
	var panel: Control = view._ui_panel
	await get_tree().process_frame
	await get_tree().process_frame
	assert_float(panel.size.y).is_greater(300.0)  # laid out: five buildings, wrapped
	assert_float(panel.position.y + panel.size.y).is_less_equal(630.0)


func test_a_wall_of_a_building_names_the_building_not_one_bunk() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	var hut := TestKit.raise_near(zone, "shelter", Vector2i(18, 12))
	view.hover = (hut.get_part("Building") as Building).tiles[0]  # a corner: timber wall
	assert_str(view._hover_text()).contains("Shelter")
	assert_str(view._hover_text()).not_contains("first bunk")


func test_the_forge_says_its_glow_rule_once() -> void:
	var view := _hub()
	view.build_key()
	var lines: Array = view._panel_lines()["lines"]
	var forge := lines.filter(func(l: Dictionary) -> bool: return str(l["text"]).begins_with("Forge"))
	assert_int(str(forge[0]["text"]).count("glow")).is_equal(1)
