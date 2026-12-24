extends Control
## Making a survivor, in Caves of Qud's order: origin, archetype, body (with bloodline and
## traits), attributes, name, summary. Reads and changes a CreationDraft only; Begin starts
## the game at Ballycastle harbour with the survivor you made.
## Dev flags after "--": --create=origin=paramedic;archetype=wildcaller;raise=eth;lower=str;
## name=Aoife;step=summary  --shot=path.png

const STEP_TITLES := {"origin": "Origin", "archetype": "Archetype", "body": "Body and traits",
	"attributes": "Attributes", "name": "Name", "summary": "Summary"}
const STEP_HELP := {
	"origin": "Who you were before the System came. Your origin gives you three aspects and the skills of your old life.",
	"archetype": "What the System woke in you. An archetype opens only if your origin has every aspect it needs.",
	"body": "Your build, the blood the System found in you, and traits. Traits cost trait points; bad traits give points back. Click a trait again to take it off.",
	"attributes": "Place 5 points. Each attribute runs from 2 to 8; lowering one below 4 gives you its point back.",
	"name": "What people on the island will call you.",
	"summary": "This is who walks out onto Ballycastle harbour.",
}
const ACCENT := Color("6fe3e0")
const TEXT := Color("e6dcc4")

var db: ContentDB
var draft: CreationDraft
var step := 0
var _title: Label
var _help: Label
var _page: Label
var _list: VBoxContainer
var _detail: Label
var _name_edit: LineEdit
var _back: Button
var _continue: Button
var save_path := "user://save"  # where the game view saves (F5, or on closing the window)
var _has_save := false
var _next: Button
var _why: Label
var _buttons: Array[Button] = []


func _ready() -> void:
	db = ContentDB.load_default()
	draft = CreationDraft.new(db)
	var saved := SaveStore.load_world(save_path, db)
	_has_save = bool(saved["ok"]) and (saved["world"] as World).active.hero() != null and (saved["world"] as World).active.is_alive((saved["world"] as World).active.hero())
	_build_ui()
	var shot := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--create="):
			_apply_dev(arg.trim_prefix("--create="))
		elif arg.begins_with("--shot="):
			shot = arg.trim_prefix("--shot=")
	_refresh()
	if shot != "":
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func step_name() -> String:
	return CreationDraft.STEPS[step]


## Whether Next can be pressed, and if not, why.
func can_go_on() -> bool:
	return next_why() == ""


func next_why() -> String:
	match step_name():
		"origin":
			return "Choose an origin." if draft.origin == "" else ""
		"archetype":
			return "Choose an archetype." if draft.archetype == "" else ""
		"body":
			return "You have spent more trait points than you have." if draft.trait_points_left() < 0 else ""
		"name":
			return "Type a name." if draft.name.strip_edges() == "" else ""
		"summary":
			var why := draft.problem()
			return "" if why == "" else "Not ready: %s." % why.replace("_", " ")
	return ""


func go_on() -> void:
	if can_go_on() and step < CreationDraft.STEPS.size() - 1:
		step += 1
	_refresh()


func back() -> void:
	step = maxi(0, step - 1)
	_refresh()


func pick(id: String) -> void:
	draft.choose(step_name(), id)
	_show_detail(id)
	_refresh()


func raise(key: String) -> void:
	draft.raise(key)
	_refresh()


func lower(key: String) -> void:
	draft.lower(key)
	_refresh()


func set_survivor_name(text: String) -> void:
	draft.name = text
	if _name_edit != null and _name_edit.text != text:
		_name_edit.text = text
	_refresh()


func option_buttons() -> Array[Button]:
	return _buttons


## The text the current page shows (attributes and summary are text pages).
func page_text() -> String:
	return _page.text


## The button that resumes the saved game (shown only when there is one).
func continue_button() -> Button:
	return _continue


## Swaps to the game, loading the saved survivor and world. Returns the game view (null if the
## save can't be read).
func continue_game() -> Node:
	if not _has_save:
		return null
	var view: Node = load("res://scenes/iso_zone.tscn").instantiate()
	view.resume_from = save_path
	get_tree().root.add_child(view)
	if get_tree().current_scene == self:
		get_tree().current_scene = view
	queue_free()
	return view


## Makes the survivor and swaps to the game. Returns the game view (null if not ready).
func begin() -> Node:
	var made := draft.build()
	if not made["ok"]:
		_why.text = "Not ready: %s." % str(made["error"]).replace("_", " ")
		return null
	var view: Node = load("res://scenes/iso_zone.tscn").instantiate()
	view.preset_hero = made["hero"]
	get_tree().root.add_child(view)
	if get_tree().current_scene == self:
		get_tree().current_scene = view
	queue_free()
	return view


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_title = _make_label(Vector2(40, 24), 21, ACCENT)
	_help = _make_label(Vector2(40, 66), 15, TEXT)
	_help.custom_minimum_size = Vector2(1200, 0)
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(40, 120)
	scroll.size = Vector2(560, 500)
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(540, 0)
	scroll.add_child(_list)
	_detail = _make_label(Vector2(640, 120), 15, TEXT)
	_detail.custom_minimum_size = Vector2(600, 0)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD
	_page = _make_label(Vector2(40, 120), 17, TEXT)
	_page.custom_minimum_size = Vector2(1180, 0)
	_page.autowrap_mode = TextServer.AUTOWRAP_WORD
	_name_edit = LineEdit.new()
	_name_edit.position = Vector2(40, 130)
	_name_edit.size = Vector2(400, 40)
	_name_edit.placeholder_text = "Your name"
	_name_edit.add_theme_font_size_override("font_size", 20)
	_name_edit.text_changed.connect(set_survivor_name)
	add_child(_name_edit)
	_back = _make_button("Back", Vector2(40, 650), back)
	_next = _make_button("Next", Vector2(160, 650), func() -> void:
		if step_name() == "summary":
			begin()
		else:
			go_on())
	_why = _make_label(Vector2(300, 658), 14, Color("d8b25a"))
	_continue = _make_button("Continue your saved survivor", Vector2(940, 650), continue_game)
	_continue.custom_minimum_size = Vector2(300, 36)
	_continue.visible = _has_save


func _refresh() -> void:
	var name_step := step_name()
	var parts := PackedStringArray()
	for i in CreationDraft.STEPS.size():
		var t: String = STEP_TITLES[CreationDraft.STEPS[i]]
		parts.append(("[%s]" % t) if i == step else t)
	_title.text = "Make your survivor   " + "  ·  ".join(parts)
	_help.text = STEP_HELP[name_step]
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	_buttons.clear()
	var listing := name_step in ["origin", "archetype", "body"]
	_list.get_parent().visible = listing
	(_list.get_parent() as Control).position = Vector2(40, 120)
	_detail.get_parent().visible = listing
	_page.get_parent().visible = name_step in ["attributes", "summary"]
	_name_edit.visible = name_step == "name"
	if listing:
		var heading := ""
		for o: Dictionary in draft.options(name_step):
			if name_step == "body" and str(o["kind"]) != heading:
				heading = str(o["kind"])
				var h := Label.new()
				h.text = {"body": "Build", "bloodline": "Bloodline", "trait": "Traits (%d points left)" % draft.trait_points_left()}.get(heading, heading)
				h.add_theme_color_override("font_color", ACCENT)
				_list.add_child(h)
			var b := Button.new()
			b.text = ("● " if bool(o["chosen"]) else "○ ") + str(o["name"])
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.disabled = not bool(o["enabled"])
			b.tooltip_text = str(o["text"]) + ("" if str(o["why"]) == "" else "\n" + str(o["why"]))
			b.set_meta("id", str(o["id"]))
			var id := str(o["id"])
			b.pressed.connect(func() -> void: pick(id))
			b.mouse_entered.connect(func() -> void: _show_detail(id))
			_list.add_child(b)
			_buttons.append(b)
	elif name_step == "attributes":
		_page.text = _attributes_text()
		_attribute_buttons()
	elif name_step == "summary":
		_page.text = "\n".join(draft.summary())
	_back.disabled = step == 0
	_next.text = "Begin" if name_step == "summary" else "Next"
	_next.disabled = not can_go_on()
	_why.text = next_why()


func _attributes_text() -> String:
	var lines := PackedStringArray(["Points left: %d" % draft.points_left(), ""])
	for key in Attributes.ORDER:
		lines.append("%s %d" % [Attributes.NAMES[key], draft.value(key)])
	lines.append("")
	var summary := draft.summary()
	for i in range(2, 5):
		lines.append(summary[i])
	return "\n".join(lines)


## A [-] and [+] beside each attribute line of the attributes page.
func _attribute_buttons() -> void:
	for i in Attributes.ORDER.size():
		var key: String = Attributes.ORDER[i]
		var row := HBoxContainer.new()
		var minus := Button.new()
		minus.text = "−"
		minus.disabled = draft.value(key) <= Attributes.CREATION_MIN
		minus.pressed.connect(func() -> void: lower(key))
		var plus := Button.new()
		plus.text = "+"
		plus.disabled = draft.points_left() <= 0 or draft.value(key) >= Attributes.CREATION_MAX
		plus.pressed.connect(func() -> void: raise(key))
		row.add_child(minus)
		row.add_child(plus)
		var l := Label.new()
		l.text = "  %s %d" % [Attributes.NAMES[key], draft.value(key)]
		row.add_child(l)
		_list.add_child(row)
	_list.get_parent().visible = true
	(_list.get_parent() as Control).position = Vector2(640, 120)


func _show_detail(id: String) -> void:
	var opt := db.options.get(id) as CreationOption
	if opt == null:
		return
	var lines := PackedStringArray([opt.display_name, "", opt.description])
	if not opt.aspects.is_empty():
		lines.append("")
		lines.append("Aspects: %s." % ", ".join(opt.aspects))
	if opt.kind == CreationOption.KIND_TRAIT:
		lines.append("")
		if opt.points >= 0:
			lines.append("Costs %d trait point%s." % [opt.points, "" if opt.points == 1 else "s"])
		else:
			lines.append("Gives back %d trait point%s." % [-opt.points, "" if opt.points == -1 else "s"])
	_detail.text = "\n".join(lines)


func _make_label(at: Vector2, size: int, color: Color) -> Label:
	var panel := MarginContainer.new()
	panel.position = at
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE  # text only: clicks reach the buttons under it
	add_child(panel)
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	panel.add_child(l)
	return l


func _make_button(text: String, at: Vector2, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = at
	b.custom_minimum_size = Vector2(100, 36)
	b.pressed.connect(action)
	add_child(b)
	return b


func _apply_dev(spec: String) -> void:
	for item in spec.split(";", false):
		var kv := item.split("=")
		match kv[0]:
			"origin", "archetype":
				step = CreationDraft.STEPS.find(kv[0])
				pick(kv[1])
			"body":
				step = 2
				pick(kv[1])
			"raise":
				raise(kv[1])
			"lower":
				lower(kv[1])
			"name":
				set_survivor_name(kv[1])
			"step":
				step = maxi(0, CreationDraft.STEPS.find(kv[1]))
