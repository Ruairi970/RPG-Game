extends GdUnitTestSuite
## Q5 Task 10: the creation screen walks Qud's steps over a CreationDraft, explains every
## locked choice, and starts the game with the survivor you made.

const SCENE := "res://scenes/creation.tscn"


func _screen() -> Node:
	var screen: Node = auto_free(load(SCENE).instantiate())
	add_child(screen)
	return screen


func _button(screen: Node, id: String) -> Button:
	for b: Button in screen.option_buttons():
		if str(b.get_meta("id", "")) == id:
			return b
	return null


func test_screen_walks_the_steps_and_starts_the_game() -> void:
	var screen := _screen()
	assert_str(screen.step_name()).is_equal("origin")
	assert_bool(screen.can_go_on()).is_false()
	assert_str(screen.next_why()).is_equal("Choose an origin.")
	assert_object(_button(screen, "paramedic")).is_not_null()
	screen.pick("paramedic")
	assert_bool(screen.can_go_on()).is_true()
	screen.go_on()
	assert_str(screen.step_name()).is_equal("archetype")
	var artificer := _button(screen, "artificer")
	assert_bool(artificer.disabled).is_true()
	assert_str(artificer.tooltip_text).contains("Needs the craft aspect")
	screen.pick("wildcaller")
	screen.go_on()
	assert_str(screen.step_name()).is_equal("body")
	screen.go_on()
	assert_str(screen.step_name()).is_equal("attributes")
	assert_str(screen.page_text()).contains("Points left: 5")
	screen.raise("eth")
	screen.lower("str")
	assert_str(screen.page_text()).contains("Points left: 5")
	assert_str(screen.page_text()).contains("Ethera 5")
	screen.go_on()
	assert_str(screen.step_name()).is_equal("name")
	assert_bool(screen.can_go_on()).is_false()
	screen.set_survivor_name("Aoife")
	screen.go_on()
	assert_str(screen.step_name()).is_equal("summary")
	assert_str(screen.page_text()).contains("Aoife, Paramedic, Wildcaller")
	screen.back()
	assert_str(screen.step_name()).is_equal("name")
	screen.go_on()
	var view: Node = auto_free(screen.begin())
	assert_object(view).is_not_null()
	assert_str((view.hero as Hero).display_name).is_equal("Aoife")
	assert_int(int((view.hero as Hero).attrs["eth"])).is_equal(5)
	assert_str((view.zone as Zone).id).is_equal(Zones.START_ZONE)
