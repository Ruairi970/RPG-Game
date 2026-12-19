extends Node2D
## Graybox view of the whole loop: depot, district map and side-view fights.
## Reads Campaign and forwards input to it. It never changes rules or randomness.
##
## Fight controls: pick an action button (or its key), then click a slot. Space ends
## the turn, B braces. Dev flags after "--": --trace=<name> (see DevTraces) and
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

const SAVE_PATH := "user://campaign.json"
const ROOM_POS := {
	"gate": Vector2(0, 420), "concourse": Vector2(140, 420), "ticket_hall": Vector2(140, 560),
	"signal_box": Vector2(280, 560), "platform": Vector2(280, 280), "patrol_hall": Vector2(420, 280),
	"flooded_track": Vector2(280, 420), "tunnel": Vector2(420, 420), "conservatory": Vector2(560, 360),
	"overpass": Vector2(560, 560),
}

var campaign := Campaign.new(42)
var selected_action := "move"
var message := ""

var _font: Font
var _status: Label
var _actions_box: HBoxContainer
var _debug: RichTextLabel
var _offer_panel: PanelContainer
var _offer_box: VBoxContainer
var _side: VBoxContainer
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

	_side = VBoxContainer.new()
	_side.position = Vector2(16, 64)
	_side.add_theme_constant_override("separation", 4)
	layer.add_child(_side)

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
	if campaign.state == Campaign.STATE_FIGHT:
		for action in campaign.hero.available_actions(campaign.db):
			var button := Button.new()
			button.text = LABELS.get(action, action)
			button.toggle_mode = TARGETED.has(action)
			button.button_pressed = action == selected_action
			button.pressed.connect(_on_action_button.bind(action))
			_actions_box.add_child(button)
		_add_button("End turn [Space]", _end_turn)
		_add_button("Break away", _retreat)


func _add_button(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	_actions_box.add_child(button)


func _rebuild_offer() -> void:
	for child in _offer_box.get_children():
		child.queue_free()
	_offer_panel.visible = campaign.state == Campaign.STATE_OFFER
	if not _offer_panel.visible:
		return
	_offer_box.add_child(_label("SYSTEM: Your conduct has been noted. Choose what you become.", 18))
	for choice: Dictionary in campaign.offer["choices"]:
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
	by_id = campaign.deed_archive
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
	var title: String = {
		Campaign.STATE_DEPOT: "The tram depot",
		Campaign.STATE_DISTRICT: "District: %s" % (campaign.expedition.room()["name"] if campaign.expedition else ""),
		Campaign.STATE_FIGHT: "Fight",
		Campaign.STATE_OFFER: "Evolution offer",
	}[campaign.state]
	var line2 := message
	if campaign.state == Campaign.STATE_FIGHT:
		var enc := campaign.encounter
		line2 = "Turn %d   Actions left %d   Noisemakers %d   Selected: %s (pick an action, then click a slot)   %s" % [
			enc.turn, enc.actions_left, enc.noisemakers, LABELS.get(selected_action, selected_action), message]
	elif campaign.expedition != null and campaign.state == Campaign.STATE_DISTRICT:
		line2 = "Resonance %d   Pack: %s   %s" % [campaign.expedition.resonance, ", ".join(campaign.expedition.pack), message]
	_status.text = "%s    %s\n%s" % [title, campaign.hero.display_name, line2]
	_rebuild_actions()
	_rebuild_side()
	_rebuild_offer()
	_debug.text = _debug_text()
	queue_redraw()


func _rebuild_side() -> void:
	for child in _side.get_children():
		child.queue_free()
	match campaign.state:
		Campaign.STATE_DEPOT:
			_depot_controls()
		Campaign.STATE_DISTRICT:
			_district_controls()


func _depot_controls() -> void:
	var st := campaign.settlement
	_side.add_child(_label("Salvage %d. Plot 1 has the only live power feed." % st.salvage, 14))
	for plot in Settlement.PLOT_COUNT:
		var name := st.def(st.plots[plot]).display_name if st.plots.has(plot) else "empty"
		_side.add_child(_label("Plot %d%s: %s" % [plot + 1, " (powered)" if plot == Settlement.POWERED_PLOT else "", name], 13))
	for structure_id in st.structure_ids():
		var def_ := st.def(structure_id)
		for plot in [0, 1]:
			var ok := st.can_build(structure_id, plot) == ""
			_side_button("Build %s on plot %d (%d salvage)" % [def_.display_name, plot + 1, def_.cost], _depot_call.bind("build", structure_id, plot), ok, st.preview(structure_id, plot))
	for plot: int in st.plots:
		if plot != Settlement.POWERED_PLOT:
			_side_button("Move %s onto power" % st.def(st.plots[plot]).display_name, _depot_call.bind("move", "", plot), true, "")
		_side_button("Reclaim %s (+%d)" % [st.def(st.plots[plot]).display_name, st.def(st.plots[plot]).cost - 1], _depot_call.bind("reclaim", "", plot), true, "")
	_side.add_child(_label("Pack: %s" % ", ".join(campaign.prep_pack), 13))
	_side_button("Pack: 2 noisemakers + bandage", _set_pack.bind(PackedStringArray(["bandage", "noisemaker", "noisemaker"])), true, "3 free slots for salvage")
	_side_button("Pack: 2 bandages", _set_pack.bind(PackedStringArray(["bandage", "bandage"])), true, "4 free slots for salvage")
	_side_button("Pack light: nothing", _set_pack.bind(PackedStringArray()), true, "6 free slots for salvage")
	_side_button("Rest (heal all wounds, free)", _depot_call.bind("rest", "", 0), true, "")
	_side_button("Save", _save, true, "")
	_side_button("Load", _load, FileAccess.file_exists(SAVE_PATH), "")
	_side_button(">> Depart for the district", _depot_call.bind("depart", "", 0), true, "")


func _district_controls() -> void:
	var exp := campaign.expedition
	var room := exp.room()
	_side.add_child(_label(str(room["text"]), 13))
	for exit: Dictionary in exp.exits():
		var target_name: String = campaign.district.room(exit["room"])["name"]
		var note := "" if exit["blocked"] == "" else "  (%s)" % exit["blocked"]
		_side_button("Go to %s%s" % [target_name, note], _district_call.bind("go", str(exit["room"])), exit["blocked"] == "", "")
	if campaign.district.salvage_left(exp.room_id) > 0:
		_side_button("Take salvage (%d here)" % campaign.district.salvage_left(exp.room_id), _district_call.bind("salvage", ""), true, "")
	if room.get("objective", false) and not campaign.district.sluice_open:
		_side_button("Open the sluice", _district_call.bind("sluice", ""), true, "")
	if exp.room_id == "overpass" and not campaign.district.shortcut_open:
		_side_button("Unchain the gate to the concourse", _district_call.bind("unchain", ""), true, "")
	if exp.room_id == "signal_box" and exp.effects.has("divert_patrol") and not exp.speaker_used:
		_side_button("Signal Loft: trigger the distant speaker", _district_call.bind("speaker", ""), true, "Draws the Maintenance Hall patrol away")
	if exp.count(Expedition.ITEM_BANDAGE) > 0:
		_side_button("Use a bandage", _district_call.bind("bandage", ""), true, "")
	if exp.room_id == District.ENTRY:
		_side_button("<< Go home", _district_call.bind("home", ""), true, "")


func _side_button(text: String, callback: Callable, enabled: bool, tooltip: String) -> void:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.tooltip_text = tooltip
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(callback)
	_side.add_child(button)


func _depot_call(what: String, structure_id: String, plot: int) -> void:
	var problem := ""
	match what:
		"build": problem = campaign.build(structure_id, plot)
		"move": problem = campaign.move_structure(plot, Settlement.POWERED_PLOT)
		"reclaim": problem = campaign.reclaim(plot)
		"rest": problem = campaign.rest()
		"depart": problem = campaign.depart()
	message = "Can't: %s" % problem if problem != "" else ""
	_refresh()


func _district_call(what: String, room_id: String) -> void:
	var problem := ""
	match what:
		"go": problem = campaign.go(room_id)
		"salvage": problem = campaign.take_salvage()
		"sluice": problem = campaign.open_sluice()
		"unchain": problem = campaign.unchain_shortcut()
		"speaker": problem = campaign.trigger_speaker()
		"bandage": problem = campaign.bandage()
		"home": problem = campaign.go_home()
	message = "Can't: %s" % problem if problem != "" else ""
	selected_action = "move"
	_refresh()


func _set_pack(items: PackedStringArray) -> void:
	campaign.set_pack(items)
	_refresh()


func _save() -> void:
	message = "Saved." if campaign.save(SAVE_PATH) == OK else "Save failed."
	_refresh()


func _load() -> void:
	var loaded := Campaign.load_from(SAVE_PATH)
	if loaded["ok"]:
		campaign = loaded["campaign"]
		message = "Loaded."
	else:
		message = "Load failed: %s" % loaded["error"]
	_refresh()


func _debug_text() -> String:
	var lines: PackedStringArray = ["[b]%s[/b]" % campaign.hero.display_name]
	for part_id: String in campaign.hero.body.parts:
		var part: BodyPart = campaign.hero.body.parts[part_id]
		lines.append("  %s %d/%d %s" % [part_id, part.hp, part.max_hp, " ".join(part.wounds)])
	if not campaign.hero.evolutions.is_empty():
		lines.append("Evolutions: %s" % ", ".join(campaign.hero.evolutions))
	if campaign.state == Campaign.STATE_FIGHT:
		lines.append("[b]Intents[/b]")
		for actor_id: String in campaign.encounter.intents:
			var intent: Intent = campaign.encounter.intents[actor_id]
			lines.append("  %s: %s slot %d, %s (%d dmg)" % [actor_id, intent.kind, intent.target_slot + 1, intent.target_part, intent.damage])
	lines.append("[b]Evidence[/b]")
	for key: String in campaign.hero.evidence.snapshot():
		lines.append("  %s = %d" % [key, campaign.hero.evidence.total(key)])
	lines.append("[b]Journal[/b]")
	var journal := campaign.journal
	for i in range(maxi(0, journal.size() - 8), journal.size()):
		lines.append("  " + journal[i])
	return "\n".join(lines)


# --- drawing ---------------------------------------------------------------------

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.09, 0.1, 0.12))
	if campaign.state == Campaign.STATE_DISTRICT:
		_draw_map()
		return
	if campaign.state == Campaign.STATE_DEPOT:
		_draw_depot()
		return
	if campaign.state != Campaign.STATE_FIGHT:
		return
	var enc := campaign.encounter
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


func _draw_depot() -> void:
	var st := campaign.settlement
	draw_string(_font, Vector2(400, 150), "Tram depot plots", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_line(Vector2(400, 200), Vector2(475, 200), Color(0.95, 0.85, 0.3), 4.0)
	draw_string(_font, Vector2(400, 190), "power feed", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.95, 0.85, 0.3))
	for plot in Settlement.PLOT_COUNT:
		var rect := Rect2(Vector2(480 + plot * 115, 170), Vector2(105, 90))
		var powered := plot == Settlement.POWERED_PLOT
		draw_rect(rect, Color(0.3, 0.28, 0.18) if powered else Color(0.2, 0.21, 0.24))
		draw_rect(rect, Color(0.95, 0.85, 0.3) if powered else Color(0.4, 0.4, 0.45), false, 2.0)
		draw_string(_font, rect.position + Vector2(6, 18), "Plot %d" % (plot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		if st.plots.has(plot):
			draw_string(_font, rect.position + Vector2(6, 48), st.def(st.plots[plot]).display_name, HORIZONTAL_ALIGNMENT_LEFT, 96, 12, Color(0.6, 0.9, 0.6))
	var effects := st.powered_effects()
	var next := "Next expedition: %s" % ("no field effect" if effects.is_empty() else st.def(st.plots[Settlement.POWERED_PLOT]).description)
	draw_multiline_string(_font, Vector2(400, 300), next, HORIZONTAL_ALIGNMENT_LEFT, 540, 13, -1, Color(0.85, 0.85, 0.85))
	if not st.memorial.is_empty():
		var names: PackedStringArray = []
		for entry: Dictionary in st.memorial:
			names.append(str(entry["name"]))
		draw_string(_font, Vector2(400, 400), "Memorial wall: %s" % ", ".join(names), HORIZONTAL_ALIGNMENT_LEFT, 540, 13, Color(0.8, 0.6, 0.6))


func _draw_map() -> void:
	var exp := campaign.expedition
	var origin := Vector2(330, 0)
	for passage: Array in District.PASSAGES:
		var color := Color(0.4, 0.4, 0.45)
		if passage[2] == "reed_bridge":
			color = Color(0.3, 0.5, 0.8)
		elif passage[2] == "shortcut":
			color = Color(0.4, 0.8, 0.4) if campaign.district.shortcut_open else Color(0.5, 0.3, 0.3)
		draw_line(origin + ROOM_POS[passage[0]], origin + ROOM_POS[passage[1]], color, 3.0)
	for room_id: String in ROOM_POS:
		var pos: Vector2 = origin + ROOM_POS[room_id]
		var fill := Color(0.25, 0.27, 0.3)
		if campaign.district.encounter_of(room_id) != "":
			fill = Color(0.5, 0.2, 0.2)
			if room_id == "patrol_hall" and exp.patrol_diverted:
				fill = Color(0.3, 0.3, 0.35)
		if campaign.district.room(room_id).get("objective", false):
			fill = Color(0.3, 0.45, 0.6) if not campaign.district.sluice_open else Color(0.25, 0.5, 0.3)
		if room_id == exp.room_id:
			fill = COLOR_HERO
		draw_rect(Rect2(pos - Vector2(55, 22), Vector2(110, 44)), fill)
		draw_string(_font, pos + Vector2(-52, -4), str(campaign.district.room(room_id)["name"]).left(16), HORIZONTAL_ALIGNMENT_LEFT, 106, 11, Color.WHITE)
		var loot := campaign.district.salvage_left(room_id)
		if loot > 0:
			draw_string(_font, pos + Vector2(-52, 14), "salvage %d" % loot, HORIZONTAL_ALIGNMENT_LEFT, 106, 11, Color(0.9, 0.8, 0.5))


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
		if campaign.state == Campaign.STATE_FIGHT and CombatLine.in_bounds(slot, depth) and event.position.y > BACK_Y - 40 and event.position.x < 960:
			_target(slot, depth)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_end_turn()
			KEY_B:
				_do({"type": "brace"})
			KEY_P:
				_do({"type": "plant_silence"})
			_:
				for action: String in ACTION_KEYS:
					if event.keycode == ACTION_KEYS[action] and campaign.hero.available_actions(campaign.db).has(action):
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
	var result := campaign.act(action)
	message = "Done: %s" % action["type"] if result["ok"] else "Can't: %s" % result["reason"]
	_refresh()


func _end_turn() -> void:
	campaign.end_turn()
	message = "Enemies acted."
	_refresh()


func _retreat() -> void:
	campaign.break_away()
	message = ""
	_refresh()


func _choose(evolution_id: String) -> void:
	campaign.choose(evolution_id)
	message = ""
	_refresh()


func _defer() -> void:
	campaign.defer_offer()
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
	var problem := DevTraces.play(campaign, DevTraces.by_name(trace_name))
	if problem != "":
		push_warning("trace %s stopped at %s" % [trace_name, problem])
		message = "Trace stopped at %s" % problem


func _capture_after_frames() -> void:
	for i in 5:
		await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	image.save_png(_shot_path)
	get_tree().quit()
