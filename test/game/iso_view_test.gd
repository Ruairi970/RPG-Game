extends GdUnitTestSuite
## The isometric screen explains itself (pillar 5) and drives the zone's rules without
## changing them. Default zone: Church Bay at 08:00.

const SCENE := "res://scenes/iso_zone.tscn"


func _view() -> Node:
	var view: Node = auto_free(load(SCENE).instantiate())
	add_child(view)
	return view


func test_every_tile_explains_itself_on_hover() -> void:
	var view := _view()
	var zone: Zone = view.zone
	for y in zone.grid.height:
		for x in zone.grid.width:
			view.hover = Vector2i(x, y)
			assert_str(view._hover_text()).override_failure_message("%d,%d" % [x, y]).is_not_empty()
	for terrain in TileGrid.LEGEND.values():
		assert_bool(view.TERRAIN_HELP.has(terrain)).override_failure_message(terrain).is_true()


func test_every_refusal_has_plain_words() -> void:
	var view := _view()
	var regex := RegEx.create_from_string('(?:_fail\\(|return |veto\\()"([a-z_]+)"')
	var world_regex := RegEx.create_from_string('(?:_refuse\\(|"reason": )"([a-z_]+)"')
	for path in ["res://rules/world/zone.gd", "res://rules/world/world.gd", "res://rules/world/talk.gd", "res://rules/world/trade.gd", "res://rules/world/parts/system_powers.gd", "res://rules/world/parts/anatomy.gd"]:
		var plain: bool = path.ends_with("world.gd") or path.ends_with("talk.gd") or path.ends_with("trade.gd")
		for m in (world_regex if plain else regex).search_all(FileAccess.get_file_as_string(path)):
			var reason := m.get_string(1)
			assert_bool(view.REASONS.has(reason)).override_failure_message("%s in %s" % [reason, path]).is_true()


func test_enemy_hover_shows_its_next_action() -> void:
	var view := _view()
	var zone: Zone = view.zone
	view.hover = (zone.entities["system_ram"] as Entity).pos
	assert_str(view._hover_text()).contains("Next: ")
	assert_str(view._hover_text()).contains("Beast: hostile")


func test_clicks_go_through_the_rules() -> void:
	var view := _view()
	var zone: Zone = view.zone
	var start := zone.hero().pos
	view._click(start + Vector2i(1, 0))
	assert_object(zone.hero().pos).is_equal(start + Vector2i(1, 0))
	view._click(Vector2i(0, 0))  # deep water far away: refused in plain words
	assert_str(view.log_lines[-1]).starts_with("Can't:")


func test_hover_explains_armour_and_hits() -> void:
	var view := _view()
	var zone: Zone = view.zone
	view.hover = (zone.entities["system_ram"] as Entity).pos
	var text: String = view._hover_text()
	assert_str(text).contains("AV")
	assert_str(text).contains("hit")
	view.aim_part = "head"
	assert_str(view._hover_text()).contains("turned aside")


func test_hover_names_an_islanders_activity() -> void:
	var view := _view()
	var zone: Zone = view.zone
	view.hover = (zone.entities["cathal"] as Entity).pos
	var text: String = view._hover_text()
	assert_str(text).contains("Cathal")
	assert_str(text).contains("Islander: wary")
	assert_str(text).contains("mending nets")
	assert_str(view._status_text()).starts_with("08:00")


func test_clicking_someone_friendly_asks_before_striking() -> void:
	var view := _view()
	var zone: Zone = view.zone
	var cathal: Entity = zone.entities["cathal"]
	cathal.pos = zone.hero().pos + Vector2i(1, -1)
	zone.plan_all()
	view._click(cathal.pos)
	assert_int(zone.deeds.of_type("hero_struck").size()).is_equal(0)
	assert_str(view.log_lines[-1]).contains("again")
	view._click(cathal.pos)
	assert_int(zone.deeds.of_type("hero_struck").size()).is_equal(1)


func test_a_throw_shows_where_it_lands_and_says_what_happened() -> void:
	var view := _view()
	var zone: Zone = view.zone
	view.mode = "rock"
	view.hover = zone.hero().pos + Vector2i(2, -2)
	assert_str(view._hover_text()).contains("Your rock lands here")
	view._click(view.hover)
	assert_str(view.log_lines[-1]).contains("rock")


func test_the_game_saves_and_loads_from_the_screen() -> void:
	var view := _view()
	var path := "user://test_view_save.json"
	view._do({"type": "wait"})
	var before := JSON.stringify((view.zone as Zone).to_dict())
	assert_int(view.save_game(path)).is_equal(OK)
	view._do({"type": "wait"})
	assert_bool(view.load_game(path)).is_true()
	assert_str(JSON.stringify((view.zone as Zone).to_dict())).is_equal(before)
	DirAccess.remove_absolute(path)
