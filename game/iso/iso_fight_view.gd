extends Node3D
## Q2 isometric graybox: one grid fight drawn HD-2D style (block tiles in a lit 3D world,
## pixel billboards, depth of field, glow). Reads TacticsFight and forwards input only.
##
## Mouse: left-click a tile beside you to step there, an enemy beside you to strike it.
## Keys: 1-6 choose the body part to aim at, R throw a rock, N throw a noisemaker,
## A use your archetype action (Mark, Hold or Salvage), Space wait, Esc cancel.
## Dev flags after "--": --site=<id> --archetype=<id> --origin=<id>
## --actions=<step:x,y;strike:id;...> --shot=path.png (save a screenshot and quit).

const TILE_TOP := 0.2
const WALL_H := 1.4
const LOW_WALL_H := 0.55
const PARTS: PackedStringArray = ["torso", "head", "arm_l", "arm_r", "leg_l", "leg_r"]
const TERRAIN_HELP := {
	TileGrid.FLOOR: "Floor. One move to cross.",
	TileGrid.WALL: "Wall. Blocks movement and sight.",
	TileGrid.LOW_WALL: "Low wall. Blocks movement, but you can see and throw over it.",
	TileGrid.WATER: "Flooded tiles. Two moves to wade through.",
	TileGrid.RUBBLE: "Rubble. Two moves to climb across.",
	TileGrid.DEEP_WATER: "Deep water. Too deep to wade; you can see and throw across it.",
}
## Plain words for every refusal the rules can give.
const REASONS := {
	"not_in_sight": "you can't see it from here (walls block sight; low walls don't)",
	"out_of_reach": "it isn't beside you",
	"out_of_range": "that's more than 5 tiles away",
	"no_clear_line": "something blocks the throw",
	"cannot_step_there": "you can't step there (walls, or cutting a wall's corner)",
	"tile_taken": "someone is already there",
	"not_enough_energy": "not enough energy; it comes back each turn",
	"not_carried": "you have none left",
	"nothing_to_salvage": "there is nothing to strip from it (enemies must be wounded first)",
	"already_salvaged": "you already took what you could",
	"not_learned": "your archetype can't do that",
	"no_enemy_there": "there is no enemy there",
	"cannot_walk": "both legs are crippled",
	"fight_over": "the fight is over",
	"not_your_turn": "it isn't your turn yet",
	"too_costly_for_your_soul": "that costs more energy than your Soul can channel at once",
	"unknown_action": "that isn't an action",
}
const NAMES := {"survivor": "You", "rail_hound": "Rail hound", "seal_bull": "Seal bull", "foghorn": "Foghorn"}

var db: ContentDB
var hero: Hero
var fight: TacticsFight
var mode := ""  # "", "rock", "noisemaker", "archetype"
var aim_part := "torso"
var hover := Vector2i(-1, -1)
var log_lines: PackedStringArray = []

var _camera: Camera3D
var _sprites: Dictionary = {}  # actor or prop id -> Sprite3D
var _marks_root: Node3D
var _hover_box: MeshInstance3D
var _ui_status: Label
var _ui_order: Label
var _ui_hover: Label
var _ui_actions: Label
var _ui_log: Label
var _shot_path := ""


func _ready() -> void:
	db = ContentDB.load_default()
	var site := "platform"
	var archetype := "breaker"
	var origin := "butcher"
	var actions := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--site="):
			site = arg.trim_prefix("--site=")
		elif arg.begins_with("--archetype="):
			archetype = arg.trim_prefix("--archetype=")
		elif arg.begins_with("--origin="):
			origin = arg.trim_prefix("--origin=")
		elif arg.begins_with("--actions="):
			actions = arg.trim_prefix("--actions=")
		elif arg.begins_with("--shot="):
			_shot_path = arg.trim_prefix("--shot=")
	var made := Hero.create(db, "hero", "Survivor", origin, "ordinary", PackedStringArray(), "coppervein", archetype)
	if not made["ok"]:
		made = Hero.create(db, "hero", "Survivor", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")
	hero = made["hero"]
	fight = Sites.build(site, "q2:" + site, hero, db)
	_build_world()
	_build_ui()
	_say("A fight starts. Every enemy shows what it will do next: read the red tiles.")
	if actions != "":
		_apply_dev_actions(actions)
	_refresh()
	if _shot_path != "":
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_path)
		get_tree().quit()


# --- world -------------------------------------------------------------------------------

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("15171c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5d6a80")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.9
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color("2a3140")
	env.fog_density = 0.012
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffd9a8")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-55, -35, 0)
	add_child(sun)

	var center := Vector3(fight.grid.width / 2.0 - 0.5, 0, fight.grid.height / 2.0 - 0.5)
	_camera = Camera3D.new()
	_camera.fov = 28
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = maxf(fight.grid.width, fight.grid.height) * 2.6
	attrs.dof_blur_far_transition = 8.0
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = 12.0
	attrs.dof_blur_near_transition = 4.0
	attrs.dof_blur_amount = 0.08
	_camera.attributes = attrs
	add_child(_camera)
	var reach := maxf(fight.grid.width, fight.grid.height)
	var offset := Vector3(1, 0, 1).normalized() * reach * 1.45 + Vector3(0, reach * 1.25, 0)
	_camera.look_at_from_position(center + offset, center, Vector3.UP)

	for y in fight.grid.height:
		for x in fight.grid.width:
			_add_tile(Vector2i(x, y))

	_marks_root = Node3D.new()
	add_child(_marks_root)
	_hover_box = _flat_quad(Color(1, 1, 1, 0.18))
	add_child(_hover_box)

	for actor_id: String in fight.actors:
		var a: TacticsActor = fight.actors[actor_id]
		_add_sprite(actor_id, a.kind, a.pos)
		if a.team == TacticsActor.TEAM_PLAYER:
			var lamp := OmniLight3D.new()
			lamp.light_color = Color("6fe3e0")
			lamp.light_energy = 1.6
			lamp.omni_range = 4.0
			lamp.position = Vector3(0, 1.4, 0)
			_sprites[actor_id].add_child(lamp)
	for prop_id: String in fight.props:
		_add_sprite(prop_id, str(fight.props[prop_id]["kind"]), fight.props[prop_id]["pos"])
		var glow := OmniLight3D.new()
		glow.light_color = Color("ffb35c")
		glow.light_energy = 1.2
		glow.omni_range = 3.5
		glow.position = Vector3(0, 1.0, 0)
		_sprites[prop_id].add_child(glow)


func _add_tile(p: Vector2i) -> void:
	var terrain := fight.grid.terrain(p)
	var shade := 0.92 + 0.08 * float((p.x * 7 + p.y * 13) % 5) / 4.0  # fixed per-tile variation, not random
	var height := TILE_TOP
	var color := Color("5a5852")
	match terrain:
		TileGrid.WALL:
			height = WALL_H
			color = Color("3b3d44")
			if p.x == fight.grid.width - 1 or p.y == fight.grid.height - 1:
				height = 0.35  # cutaway: walls nearest the camera are cut low so they never hide a tile
		TileGrid.LOW_WALL:
			height = LOW_WALL_H
			color = Color("6b6a62")
		TileGrid.WATER:
			height = 0.08
			color = Color("244a5c")
		TileGrid.RUBBLE:
			height = 0.32
			color = Color("6e6456")
		TileGrid.DEEP_WATER:
			height = 0.04
			color = Color("17313f")
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.98, height, 0.98)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color * shade
	mat.roughness = 0.9
	if terrain == TileGrid.WATER or terrain == TileGrid.DEEP_WATER:
		mat.roughness = 0.1
		mat.metallic = 0.3
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = Vector3(p.x, height / 2.0, p.y)
	add_child(node)


func _add_sprite(id: String, kind: String, at: Vector2i) -> void:
	var s := Sprite3D.new()
	s.texture = PixelSprites.texture(kind)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.pixel_size = 0.065
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.shaded = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.offset = Vector2(0, s.texture.get_height() / 2.0)
	s.position = _world(at)
	add_child(s)
	_sprites[id] = s


func _world(p: Vector2i) -> Vector3:
	return Vector3(p.x, TILE_TOP, p.y)


func _flat_quad(color: Color) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(0.94, 0.94)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(color.r, color.g, color.b)
	mat.emission_energy_multiplier = 0.6
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	return node


# --- UI ----------------------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui_order = _label(layer, Vector2(16, 12), 15)
	_ui_status = _label(layer, Vector2(16, 44), 14)
	_ui_hover = _label(layer, Vector2(910, 120), 14)
	_ui_hover.custom_minimum_size = Vector2(340, 0)
	_ui_hover.autowrap_mode = TextServer.AUTOWRAP_WORD
	_ui_actions = _label(layer, Vector2(16, 650), 14)
	_ui_log = _label(layer, Vector2(16, 150), 13)
	_ui_log.custom_minimum_size = Vector2(620, 0)
	_ui_log.autowrap_mode = TextServer.AUTOWRAP_WORD


func _label(layer: CanvasLayer, at: Vector2, font_size: int) -> Label:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.78)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	panel.position = at
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color("e6dcc4"))
	panel.add_child(l)
	layer.add_child(panel)
	return l


func _refresh() -> void:
	for actor_id: String in _sprites:
		var s: Sprite3D = _sprites[actor_id]
		if fight.actors.has(actor_id):
			var a: TacticsActor = fight.actors[actor_id]
			s.visible = a.is_alive()
			s.position = _world(a.pos)
			s.modulate = Color(1, 0.75, 0.75) if fight.is_marked(actor_id) else Color.WHITE
	for child in _marks_root.get_children():
		child.queue_free()
	for actor_id: String in fight.intents:
		var it: Dictionary = fight.intents[actor_id]
		match str(it["kind"]):
			"melee":
				_mark_tile(fight.actors[str(it["target"])].pos, Color(0.9, 0.2, 0.15, 0.55))
			"ranged":
				for t: Vector2i in it["tiles"]:
					_mark_tile(t, Color(0.95, 0.45, 0.1, 0.55))
			"move":
				_mark_tile(it["step"], Color(0.95, 0.85, 0.4, 0.25))
	var names := PackedStringArray()
	for actor_id in fight.timeline(8):
		names.append(_name(actor_id))
	_ui_order.text = "Next to act:  " + "  >  ".join(names)
	_ui_status.text = _status_text()
	_ui_actions.text = _actions_text()
	_ui_log.text = "\n".join(log_lines.slice(maxi(0, log_lines.size() - 5)))
	_ui_hover.text = _hover_text()
	_hover_box.visible = fight.grid.in_bounds(hover)
	if _hover_box.visible:
		_hover_box.position = _world(hover) + Vector3(0, 0.02, 0)


func _mark_tile(p: Vector2i, color: Color) -> void:
	var q := _flat_quad(color)
	q.position = _world(p) + Vector3(0, 0.015, 0)
	_marks_root.add_child(q)


func _status_text() -> String:
	var h := fight.hero()
	var parts := PackedStringArray()
	for part_id in PARTS:
		var part := h.body.part(part_id)
		parts.append("%s %d/%d%s" % [part_id.replace("_", " "), part.hp, part.max_hp, " (crippled)" if part.is_crippled() else ""])
	var lines := PackedStringArray([
		"%s, level %d %s" % [hero.display_name, hero.level, db.options[hero.archetype_id].display_name],
		"Energy %d/%d (+%d each turn)" % [fight.energy, fight.max_energy, fight.energy_restored],
		"Body: " + ", ".join(parts),
		"Aiming at: %s    Rocks %d, noisemakers %d" % [aim_part.replace("_", " "), int(fight.items.get("rock", 0)), int(fight.items.get("noisemaker", 0))],
	])
	if fight.outcome != TacticsFight.OUTCOME_ONGOING:
		lines.append("FIGHT OVER: %s" % fight.outcome.to_upper())
	return "\n".join(lines)


func _actions_text() -> String:
	var verb: String = {"breaker": "Hold (3 energy)", "wildcaller": "Mark (4 energy)", "artificer": "Salvage (2 energy)"}.get(hero.archetype_id, "-")
	var now: String = {"": "Click a tile beside you to step, or an enemy beside you to strike.",
		"rock": "Throw a rock: click a tile in sight within 5.",
		"noisemaker": "Throw a noisemaker: click a tile. Sound hunters go to it.",
		"archetype": "%s: click a target." % verb}[mode]
	return "%s\n[1-6] aim part  [R] rock  [N] noisemaker  [A] %s  [Space] wait  [Esc] cancel" % [now, verb]


func _hover_text() -> String:
	if not fight.grid.in_bounds(hover):
		return "Point at a tile, an enemy or yourself to see what it is."
	var lines := PackedStringArray([TERRAIN_HELP.get(fight.grid.terrain(hover), "")])
	var who := fight.occupant(hover)
	if fight.actors.has(who):
		var a: TacticsActor = fight.actors[who]
		lines.append("")
		lines.append("%s  (speed %d)" % [_name(who), a.speed])
		for part_id: String in a.body.parts:
			var part: BodyPart = a.body.parts[part_id]
			lines.append("  %s %d/%d" % [part_id.replace("_", " "), part.hp, part.max_hp])
		if a.team == TacticsActor.TEAM_ENEMY:
			lines.append("Next: " + fight.describe_intent(who))
			if fight.is_marked(who):
				lines.append("Marked: your next hit on it does 2 more.")
	elif fight.props.has(who):
		lines.append("")
		lines.append("%s. Blocks the way. An Artificer can salvage it." % NAMES.get(str(fight.props[who]["kind"]), "Prop"))
	if not fight.grid.can_see(fight.hero().pos, hover):
		lines.append("You cannot see this tile from where you stand.")
	return "\n".join(lines)


func _name(actor_id: String) -> String:
	if actor_id == fight.hero_id:
		return "You"
	var a: TacticsActor = fight.actors.get(actor_id)
	if a == null:
		return actor_id
	var tail := actor_id.get_slice("_", actor_id.get_slice_count("_") - 1)
	var suffix := tail if tail.is_valid_int() else ""
	return ("%s %s" % [NAMES.get(a.kind, a.kind), suffix]).strip_edges()


func _say(line: String) -> void:
	log_lines.append(line)


# --- input -------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover = _tile_under(event.position)
		_refresh()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click(_tile_under(event.position))
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
				aim_part = PARTS[event.keycode - KEY_1]
			KEY_R:
				mode = "rock"
			KEY_N:
				mode = "noisemaker"
			KEY_A:
				if hero.archetype_id == "breaker":
					_do({"type": "hold"})
				else:
					mode = "archetype"
			KEY_SPACE:
				_do({"type": "wait"})
			KEY_ESCAPE:
				mode = ""
		_refresh()


func _tile_under(screen: Vector2) -> Vector2i:
	var origin := _camera.project_ray_origin(screen)
	var dir := _camera.project_ray_normal(screen)
	if absf(dir.y) < 0.0001:
		return Vector2i(-1, -1)
	var t := (TILE_TOP - origin.y) / dir.y
	var p := origin + dir * t
	return Vector2i(roundi(p.x), roundi(p.z))


func _click(p: Vector2i) -> void:
	if not fight.grid.in_bounds(p):
		return
	var who := fight.occupant(p)
	match mode:
		"rock", "noisemaker":
			_do({"type": "throw", "item": mode, "to": p})
		"archetype":
			var verb: String = {"wildcaller": "mark", "artificer": "salvage"}.get(hero.archetype_id, "")
			_do({"type": verb, "target": who})
		_:
			if fight.actors.has(who) and (fight.actors[who] as TacticsActor).team == TacticsActor.TEAM_ENEMY:
				_do({"type": "strike", "target": who, "part": aim_part})
			else:
				_do({"type": "step", "to": p})
	_refresh()


func _do(action: Dictionary) -> void:
	var before := fight.deeds.entries.size()
	var result := fight.act(action)
	if not result["ok"]:
		_say("Can't: %s." % REASONS.get(str(result["reason"]), str(result["reason"]).replace("_", " ")))
		return
	mode = ""
	for i in range(before, fight.deeds.entries.size()):
		var d: Dictionary = fight.deeds.entries[i]
		match str(d["type"]):
			"hero_struck":
				_say("You hit %s in the %s." % [_name(str(d["target"])), str(d["part"]).replace("_", " ")])
			"enemy_struck":
				_say("%s hits you in the %s for %d." % [_name(str(d["actor"])), str(d["part"]).replace("_", " "), int(d["damage"])])
			"killed":
				_say("%s falls." % _name(str(d["target"])))
			"critical":
				_say("CRITICAL CONDITION. The next blow to a vital part kills you.")
			"marked":
				_say("You mark %s." % _name(str(d["target"])))
			"lured":
				_say("%s goes after the noise." % _name(str(d["target"])))


## Dev only: "step:3,2;strike:hound_0;wait;throw:noisemaker:4,5;mark:seal_bull;hold;part:leg_l".
func _apply_dev_actions(spec: String) -> void:
	for raw in spec.split(";", false):
		var bits := raw.split(":")
		match bits[0]:
			"step":
				var xy := bits[1].split(",")
				_do({"type": "step", "to": Vector2i(int(xy[0]), int(xy[1]))})
			"strike":
				_do({"type": "strike", "target": bits[1], "part": aim_part})
			"throw":
				var xy := bits[2].split(",")
				_do({"type": "throw", "item": bits[1], "to": Vector2i(int(xy[0]), int(xy[1]))})
			"mark", "salvage":
				_do({"type": bits[0], "target": bits[1]})
			"hover":
				var xy := bits[1].split(",")
				hover = Vector2i(int(xy[0]), int(xy[1]))
			"part":
				aim_part = bits[1]
			_:
				_do({"type": bits[0]})
