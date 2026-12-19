extends Node2D
## Graybox view of the bell orchard. Draws the line, occupants and telegraphed
## intents, and forwards input to GameSession. It never changes rules or randomness.
##
## Controls: pick an action button (or its key), then click a slot. Space ends the
## turn, B braces, R resets. Dev flags after "--": --trace=lure|protect|both and
## --shot=path.png save a screenshot and quit.

const SLOT_W := 112.0
const LINE_X := 56.0
const FRONT_Y := 430.0
const BACK_Y := 300.0
const CELL_H := 110.0

const COLOR_HERO := Color(0.35, 0.6, 0.95)
const COLOR_ALLY := Color(0.95, 0.75, 0.3)
const COLOR_ENEMY := Color(0.85, 0.3, 0.3)
const COLOR_PROP := Color(0.6, 0.6, 0.6)

const ACTION_KEYS := {
	"move": KEY_M, "strike": KEY_S, "throw_noise": KEY_T, "guard": KEY_G,
	"cast_sound": KEY_C, "shelter_swarm": KEY_L,
}
const TARGETED := ["move", "strike", "throw_noise", "guard", "cast_sound", "shelter_swarm"]
const LABELS := {
	"move": "Move [M]", "strike": "Strike [S]", "throw_noise": "Throw noise [T]",
	"guard": "Guard ally [G]", "brace": "Brace [B]", "cast_sound": "Cast sound [C]",
	"shelter_swarm": "Shelter swarm [L]", "plant_silence": "Plant silence [P]",
}

var session := GameSession.new(42)
var selected_action := "move"
var message := "Pick an action, then click a slot."

var _font: Font
var _status: Label
var _actions_box: HBoxContainer
var _debug: RichTextLabel
var _offer_panel: PanelContainer
var _offer_box: VBoxContainer
var _shot_path := ""


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_build_ui()
	_parse_dev_args()
	_refresh()


# --- UI ------------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_status = Label.new()
	_status.position = Vector2(16, 12)
	_status.add_theme_font_size_override("font_size", 18)
	layer.add_child(_status)

	_actions_box = HBoxContainer.new()
	_actions_box.position = Vector2(16, 600)
	_actions_box.add_theme_constant_override("separation", 6)
	layer.add_child(_actions_box)

	_debug = RichTextLabel.new()
	_debug.position = Vector2(960, 48)
	_debug.size = Vector2(304, 540)
	_debug.bbcode_enabled = true
	_debug.add_theme_font_size_override("normal_font_size", 12)
	layer.add_child(_debug)

	_offer_panel = PanelContainer.new()
	_offer_panel.position = Vector2(120, 90)
	_offer_panel.size = Vector2(720, 460)
	_offer_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.08, 0.1, 0.97)
	style.border_color = Color(0.95, 0.75, 0.3)
	style.set_border_width_all(2)
	style.set_content_margin_all(16)
	_offer_panel.add_theme_stylebox_override("panel", style)
	layer.add_child(_offer_panel)
	_offer_box = VBoxContainer.new()
	_offer_box.add_theme_constant_override("separation", 10)
	_offer_panel.add_child(_offer_box)


func _rebuild_actions() -> void:
	for child in _actions_box.get_children():
		child.queue_free()
	if session.state == GameSession.STATE_FIGHT or session.state == GameSession.STATE_TRIAL:
		for action in session.available_actions():
			var button := Button.new()
			button.text = LABELS.get(action, action)
			button.toggle_mode = TARGETED.has(action)
			button.button_pressed = action == selected_action
			button.pressed.connect(_on_action_button.bind(action))
			_actions_box.add_child(button)
		_add_button("End turn [Space]", _end_turn)
		_add_button("Retreat", _retreat)
	_add_button("Reset [R]", _reset)


func _add_button(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	_actions_box.add_child(button)


func _rebuild_offer() -> void:
	for child in _offer_box.get_children():
		child.queue_free()
	_offer_panel.visible = session.state == GameSession.STATE_OFFER
	if not _offer_panel.visible:
		return
	_offer_box.add_child(_label("SYSTEM: Your conduct has been noted. Choose what you become.", 18))
	for choice: Dictionary in session.offer["choices"]:
		var button := Button.new()
		button.text = "%s\n\"%s\"\nCost: %s\nBecause: %s" % [
			choice["display_name"], choice["explanation"], choice["cost"], _describe_reasons(choice["reasons"]),
		]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_choose.bind(str(choice["evolution_id"])))
		_offer_box.add_child(button)
	var defer_button := Button.new()
	defer_button.text = "Defer: keep this offer for later"
	defer_button.pressed.connect(_defer)
	_offer_box.add_child(defer_button)


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	return label


func _describe_reasons(deed_ids: Array) -> String:
	if deed_ids.is_empty():
		return "anyone who keeps going"
	var by_id := {}
	for deed: Dictionary in session.last_report.get("credited_deeds", []):
		by_id[deed["id"]] = deed
	var parts: PackedStringArray = []
	for deed_id: String in deed_ids:
		parts.append(_describe_deed(by_id.get(deed_id, {"id": deed_id, "type": "?"})))
	return "; ".join(parts)


func _describe_deed(deed: Dictionary) -> String:
	match str(deed.get("type", "")):
		"lured_strike":
			return "turn %d, your noise made the %s strike the %s" % [deed["turn"], deed["actor"], deed["target_kind"]]
		"intercepted":
			return "turn %d, you took the blow meant for the %s" % [deed["turn"], str(deed["target_kind"]).replace("_", " ")]
		_:
			return str(deed.get("id", ""))


func _refresh() -> void:
	var enc := session.encounter
	var title: String = {
		GameSession.STATE_FIGHT: "Fight 1: the drowned bell orchard",
		GameSession.STATE_OFFER: "Evolution offer",
		GameSession.STATE_TRIAL: "Fight 2: try what you became",
		GameSession.STATE_DONE: "Run over (%s). Press R to play again." % session.last_report.get("outcome", ""),
	}[session.state]
	_status.text = "%s    Turn %d    Actions left %d    Noisemakers %d    Selected: %s\n%s" % [
		title, enc.turn, enc.actions_left, enc.noisemakers, LABELS.get(selected_action, selected_action), message,
	]
	_rebuild_actions()
	_rebuild_offer()
	_debug.text = _debug_text()
	queue_redraw()


func _debug_text() -> String:
	var enc := session.encounter
	var lines: PackedStringArray = ["[b]Hero[/b]"]
	var h := enc.hero()
	for part_id: String in h.body.parts:
		var part: BodyPart = h.body.parts[part_id]
		lines.append("  %s %d/%d %s" % [part_id, part.hp, part.max_hp, " ".join(part.wounds)])
	lines.append("[b]Intents[/b]")
	for actor_id: String in enc.intents:
		var intent: Intent = enc.intents[actor_id]
		lines.append("  %s: %s slot %d (%d dmg, %s)" % [actor_id, intent.kind, intent.target_slot + 1, intent.damage, intent.cause])
	lines.append("[b]Evidence[/b]")
	for key: String in session.hero.evidence.snapshot():
		lines.append("  %s = %d" % [key, session.hero.evidence.total(key)])
	if not session.offer.is_empty():
		lines.append("[b]Offer debug[/b]")
		for evo_id: String in session.offer["debug"]:
			lines.append("  %s: %s" % [evo_id, session.offer["debug"][evo_id]])
	lines.append("[b]Deeds this fight[/b]")
	var entries := enc.deeds.entries
	for i in range(maxi(0, entries.size() - 10), entries.size()):
		var deed: Dictionary = entries[i]
		lines.append("  t%d %s %s>%s [%s]" % [deed["turn"], deed["type"], deed["actor"], deed["target"], deed["credit"]])
	return "\n".join(lines)


# --- drawing ---------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.09, 0.1, 0.12))
	var enc := session.encounter
	for slot in CombatLine.SLOT_COUNT:
		for depth in [CombatLine.BACK, CombatLine.FRONT]:
			var rect := _cell_rect(slot, depth)
			var fill := Color(0.16, 0.17, 0.2) if depth == CombatLine.FRONT else Color(0.13, 0.14, 0.16)
			if slot == enc.silence_slot():
				fill = Color(0.2, 0.25, 0.35)
			draw_rect(rect, fill)
			draw_rect(rect, Color(0.3, 0.32, 0.36), false, 1.0)
		draw_string(_font, Vector2(LINE_X + slot * SLOT_W + 46, FRONT_Y + CELL_H + 22), str(slot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.6, 0.6))
		if slot == enc.echo_slot():
			draw_string(_font, Vector2(LINE_X + slot * SLOT_W + 8, BACK_Y - 8), "echo", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.9, 1.0))
	for prop_id: String in enc.props:
		var prop: Prop = enc.props[prop_id]
		_draw_occupant(prop.slot, prop.depth, COLOR_PROP, prop.kind, "struck %d" % int(prop.state.get("struck", 0)))
	for combatant_id: String in enc.combatants:
		var c: Combatant = enc.combatants[combatant_id]
		if not c.is_alive() or c.slot < 0:
			continue
		var color := COLOR_HERO if c.team == Combatant.TEAM_PLAYER else (COLOR_ALLY if c.team == Combatant.TEAM_ALLY else COLOR_ENEMY)
		var detail := _hp_summary(c)
		if c.id == enc.hero_id and enc.sheltered_id() != "":
			detail += "  carrying light"
		_draw_occupant(c.slot, c.depth, color, c.kind, detail)
	for actor_id: String in enc.intents:
		_draw_intent(enc, enc.intents[actor_id])


func _draw_occupant(slot: int, depth: int, color: Color, title: String, detail: String) -> void:
	var rect := _cell_rect(slot, depth).grow(-10)
	draw_rect(rect, color)
	draw_string(_font, rect.position + Vector2(4, 18), title, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 8, 13, Color.BLACK)
	draw_string(_font, rect.position + Vector2(4, 36), detail, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 8, 12, Color.BLACK)


func _draw_intent(enc: Encounter, intent: Intent) -> void:
	var actor: Combatant = enc.combatants[intent.actor_id]
	if intent.kind != Intent.ATTACK or not actor.is_alive():
		return
	var from := _cell_rect(actor.slot, actor.depth).get_center() + Vector2(0, -60)
	var to := Vector2(LINE_X + intent.target_slot * SLOT_W + SLOT_W / 2, BACK_Y - 30)
	draw_line(from, to, Color(1, 0.4, 0.3), 3.0)
	draw_circle(to, 8, Color(1, 0.4, 0.3))
	var target_name := intent.intended_victim_id if intent.intended_victim_id != "" else "empty"
	draw_string(_font, to + Vector2(-40, -14), "%d dmg -> %s" % [intent.damage, target_name], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.6, 0.5))


func _hp_summary(c: Combatant) -> String:
	if c.body.has_part("torso"):
		return "torso %d" % c.body.part("torso").hp
	var first: BodyPart = c.body.parts.values()[0]
	return "%s %d" % [first.id, first.hp]


func _cell_rect(slot: int, depth: int) -> Rect2:
	var y := FRONT_Y if depth == CombatLine.FRONT else BACK_Y
	return Rect2(LINE_X + slot * SLOT_W, y, SLOT_W, CELL_H)


# --- input -------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var slot := int(floor((event.position.x - LINE_X) / SLOT_W))
		var depth := CombatLine.BACK if event.position.y < FRONT_Y else CombatLine.FRONT
		if CombatLine.in_bounds(slot, depth) and event.position.y > BACK_Y - 40:
			_target(slot, depth)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_end_turn()
			KEY_B:
				_do({"type": "brace"})
			KEY_P:
				_do({"type": "plant_silence"})
			KEY_R:
				_reset()
			_:
				for action: String in ACTION_KEYS:
					if event.keycode == ACTION_KEYS[action] and session.available_actions().has(action):
						selected_action = action
						message = "Now click a slot."
						_refresh()


func _on_action_button(action: String) -> void:
	if TARGETED.has(action):
		selected_action = action
		message = "Now click a slot."
		_refresh()
	else:
		_do({"type": action})


func _target(slot: int, depth: int) -> void:
	var action := {"type": selected_action, "slot": slot, "depth": depth}
	if selected_action == "strike":
		action["part"] = "torso"
	_do(action)


func _do(action: Dictionary) -> void:
	var result := session.act(action)
	message = "Done: %s" % action["type"] if result["ok"] else "Can't: %s" % result["reason"]
	_refresh()


func _end_turn() -> void:
	session.end_turn()
	message = "Enemies acted."
	_refresh()


func _retreat() -> void:
	session.retreat()
	message = "You fell back."
	_refresh()


func _reset() -> void:
	session.reset()
	selected_action = "move"
	message = "Reset."
	_refresh()


func _choose(evolution_id: String) -> void:
	session.choose(evolution_id)
	message = "You became something new. Try it."
	_refresh()


func _defer() -> void:
	session.defer()
	message = "Offer kept for later."
	_refresh()


# --- dev capture ----------------------------------------------------------------------

func _parse_dev_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_path = arg.trim_prefix("--shot=")
		elif arg.begins_with("--trace="):
			_apply_trace(arg.trim_prefix("--trace="))
	if _shot_path != "":
		_capture_after_frames.call_deferred()


func _apply_trace(trace_name: String) -> void:
	var trace: Array = {"lure": DevTraces.LURE, "protect": DevTraces.PROTECT, "both": DevTraces.BOTH, "trial_ribs": DevTraces.TRIAL_RIBS, "trial_hush": DevTraces.TRIAL_HUSH}.get(trace_name, [])
	for step: Variant in trace:
		if step is String and step == "end":
			session.end_turn()
		elif step is String and step == "retreat":
			session.retreat()
		elif step is String and step.begins_with("choose:"):
			session.choose(step.trim_prefix("choose:"))
		else:
			session.act(step)


func _capture_after_frames() -> void:
	for i in 5:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	image.save_png(_shot_path)
	get_tree().quit()
