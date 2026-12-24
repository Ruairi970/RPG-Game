extends GdUnitTestSuite
## Q8.1 task 5 (docs/plans/q8-classes.md): the System panel at the level 5 gate, the class action
## on V, and what hover and the log say.

const VIEW := "res://scenes/iso_zone.tscn"


func _view(zone_id: String) -> Node:
	var view: Node = auto_free(load(VIEW).instantiate())
	add_child(view)
	view.save_path = "user://test_classes_save"
	view.world_seed = 5
	view.start(zone_id, 12 * 60)
	return view


func _texts(lines: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for l: Dictionary in lines:
		out.append(str(l["text"]))
	return out


func test_reaching_the_gate_opens_the_system_panel() -> void:
	var view := _view("church_bay")
	view.hero.gain_xp(4 * Hero.XP_PER_LEVEL, view.db)
	view._do({"type": "wait"})
	assert_bool(view.class_open).is_true()
	var panel: Dictionary = view._panel_lines()
	assert_str(str(panel["text"])).contains("Level 5")
	assert_bool(view.log_lines[-1].contains("choose")).is_true()


func test_the_panel_shows_earned_and_locked_classes_and_choosing_takes_one() -> void:
	var view := _view("church_bay")
	view.hero.gain_xp(4 * Hero.XP_PER_LEVEL, view.db)
	view.class_key()
	var panel: Dictionary = view._panel_lines()
	var text := str(panel["text"])
	var offers: Array = view.hero.class_offers(view.db)
	var locked: Dictionary = offers.filter(func(o: Dictionary) -> bool: return not bool(o["eligible"]))[0]
	assert_str(text).contains(str(locked["name"]))
	assert_str(text).contains("0 of")
	assert_str(text).contains(str(locked["hint"]))
	var choices := _texts(panel["lines"])
	var at := -1
	for i in choices.size():
		if choices[i].begins_with("Become a "):
			at = i
			break
	assert_int(at).is_not_equal(-1)
	var baseline: Dictionary = offers.filter(func(o: Dictionary) -> bool: return bool(o["baseline"]))[0]
	view._pick(at)
	assert_str(view.hero.class_id).is_equal(str(baseline["id"]))
	assert_bool(view.class_open).is_false()
	assert_str(view.log_lines[-1]).contains(str(baseline["name"]))


func test_a_locked_class_is_listed_but_cannot_be_picked() -> void:
	var view := _view("church_bay")
	view.hero.gain_xp(4 * Hero.XP_PER_LEVEL, view.db)
	view.class_key()
	var lines: Array = view._panel_lines()["lines"]
	for l: Dictionary in lines:
		if str(l["text"]).contains("not yet"):
			assert_bool(l["enabled"]).is_false()


func test_v_uses_the_class_action_and_hover_shows_what_it_would_do() -> void:
	var view := _view("church_bay")
	view.hero.gain_xp(4 * Hero.XP_PER_LEVEL, view.db)
	var cls := ""
	for o: Dictionary in view.hero.class_offers(view.db):
		if bool(o["baseline"]):
			cls = str(o["id"])
	view.world.choose_class(cls)
	view.class_open = false
	assert_str(view._actions_text()).contains("[V] ")
	view.class_key()
	var action := str((view.db.classes[cls] as ClassDef).actions[0])
	if action == "lamp":
		assert_bool(view.zone.deeds.of_type("lamp_set").is_empty()).is_false()
		return
	assert_str(view.mode).is_equal("class")
	view.hover = view.zone.hero().pos + Vector2i(1, 0)
	assert_str(view._hover_text()).contains("energy")


func test_the_xp_line_points_to_the_gate() -> void:
	var view := _view("church_bay")
	view.hero.gain_xp(4 * Hero.XP_PER_LEVEL + 50, view.db)
	assert_str(view._status_text()).contains("choose your class (V)")


func test_the_status_line_names_the_class() -> void:
	var view := _view("church_bay")
	view.hero.gain_xp(4 * Hero.XP_PER_LEVEL, view.db)
	var cls := ""
	for o: Dictionary in view.hero.class_offers(view.db):
		if bool(o["baseline"]):
			cls = str(o["id"])
	view.world.choose_class(cls)
	assert_str(view._status_text()).contains((view.db.classes[cls] as ClassDef).display_name)


## Play-through 8: a numpad key walked the hero behind the open System panel.
func test_step_keys_do_nothing_while_the_system_panel_is_open() -> void:
	var view := _view("church_bay")
	view.hero.gain_xp(4 * Hero.XP_PER_LEVEL, view.db)
	view.class_key()
	var at: Vector2i = view.zone.hero().pos
	for key in [KEY_DOWN, KEY_UP, KEY_LEFT, KEY_RIGHT, KEY_KP_1, KEY_KP_3, KEY_KP_7, KEY_KP_9]:
		view._step_key(key)
	assert_that(view.zone.hero().pos).is_equal(at)


## Play-through 9: the panel ran the height of the screen with two classes.
func test_the_system_panel_stays_short() -> void:
	for start: Array in [["breaker", "butcher"], ["wildcaller", "electrician"], ["artificer", "electrician"]]:
		var view := _view("church_bay")
		view.start("church_bay", 12 * 60, start[0], start[1])
		view.hero.gain_xp(4 * Hero.XP_PER_LEVEL, view.db)
		view.class_key()
		var text := str(view._panel_lines()["text"])
		assert_int(text.length()).override_failure_message("%s panel is %d long" % [start[0], text.length()]).is_less(900)


## Play-through 6: the key bar kept Salvage at 2 energy for a Lampwright.
func test_the_key_bar_shows_the_salvage_cost_the_class_gives() -> void:
	var view := _view("church_bay")
	view.start("church_bay", 12 * 60, "artificer", "electrician")
	view.hero.gain_xp(4 * Hero.XP_PER_LEVEL, view.db)
	view.world.choose_class("lampwright")
	assert_str(view._actions_text()).contains("Salvage (1 energy)")


## Play-through 12: a deed that counts toward a class went into the path without a word.
func test_a_new_path_entry_is_told_in_the_log() -> void:
	var view := _view("church_bay")
	view.start("church_bay", 12 * 60, "artificer", "electrician")
	if not view.hero.recipes.has("torch"):
		view.hero.recipes.append("torch")
	for bp in ["cloth", "timber"]:
		view.zone.give(view.zone.hero(), view.db.blueprints.spawn(bp, "test_%s" % bp))
	var before: int = view.hero.journal.entries.size()
	view._do({"type": "craft", "recipe": "torch"})
	assert_int(view.hero.journal.entries.size()).is_greater(before)
	assert_str("\n".join(view.log_lines)).contains("Your path:")
