extends GdUnitTestSuite
## Q2: the isometric screen explains itself (pillar 5) and drives the rules without changing them.

const SCENE := "res://scenes/iso_fight.tscn"


func _view() -> Node:
	var view: Node = auto_free(load(SCENE).instantiate())
	add_child(view)
	return view


func test_every_tile_explains_itself_on_hover() -> void:
	var view := _view()
	var fight: TacticsFight = view.fight
	for y in fight.grid.height:
		for x in fight.grid.width:
			view.hover = Vector2i(x, y)
			assert_str(view._hover_text()).override_failure_message("%d,%d" % [x, y]).is_not_empty()
	for terrain in TileGrid.LEGEND.values():
		assert_bool(view.TERRAIN_HELP.has(terrain)).override_failure_message(terrain).is_true()


func test_every_refusal_has_plain_words() -> void:
	var view := _view()
	var source := FileAccess.get_file_as_string("res://rules/tactics/tactics_fight.gd")
	var regex := RegEx.create_from_string('(?:_fail\\(|return )"([a-z_]+)"')
	for m in regex.search_all(source):
		var reason := m.get_string(1)
		assert_bool(view.REASONS.has(reason)).override_failure_message(reason).is_true()


func test_enemy_hover_shows_its_next_action() -> void:
	var view := _view()
	var fight: TacticsFight = view.fight
	view.hover = (fight.actors["hound_0"] as TacticsActor).pos
	assert_str(view._hover_text()).contains("Next: ")


func test_clicks_go_through_the_rules() -> void:
	var view := _view()
	var fight: TacticsFight = view.fight
	var start := fight.hero().pos
	view._click(start + Vector2i(1, 0))
	assert_object(fight.hero().pos).is_equal(start + Vector2i(1, 0))
	view._click(Vector2i(0, 0))  # a wall corner far away: refused in plain words
	assert_str(view.log_lines[-1]).starts_with("Can't:")
