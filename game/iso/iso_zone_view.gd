extends Node3D
## The isometric view of one zone, HD-2D style: block tiles in a lit 3D world, pixel
## billboards, depth of field and glow. Reads a Zone and forwards input only.
##
## Mouse: left-click a tile beside you to step there, a creature beside you to strike it,
## your own tile or one beside you to pick up what lies there.
## Keys: 1-6 aim at a part of the creature under the pointer, R throw a rock, N throw a
## noisemaker, A use your archetype action (Mark, Hold or Salvage), Space wait, Esc cancel,
## F5 save, F9 load. Striking someone who isn't hostile asks for a second click.
## Dev flags after "--": --zone=<id> (alias --site=) --minute=<0-1439> --archetype=<id>
## --origin=<id> --actions=<step:x,y;strike:id;wait:30;...> --shot=path.png (save and quit).

const TILE_TOP := 0.2
const WALL_H := 1.4
const LOW_WALL_H := 0.55
const VIEW_REACH := 15.0  # tiles framed around the hero
const TERRAIN_HELP := {
	TileGrid.FLOOR: "Ground. One move to cross.",
	TileGrid.WALL: "Wall. Blocks movement and sight.",
	TileGrid.LOW_WALL: "Low wall. Blocks movement, but you can see and throw over it.",
	TileGrid.WATER: "Flooded tiles. Two moves to wade through.",
	TileGrid.RUBBLE: "Rubble. Two moves to climb across.",
	TileGrid.DEEP_WATER: "Deep water. Too deep to wade; you can see and throw across it.",
}
## Plain words for every refusal the rules can give.
const REASONS := {
	"no_hero": "you are dead",
	"not_your_turn": "it isn't your turn yet",
	"cannot_walk": "both legs are crippled",
	"blocked": "you can't step there (walls, water, someone in the way, or a wall's corner)",
	"unknown_action": "that isn't an action",
	"no_target_there": "there is no one there to aim at",
	"out_of_reach": "it isn't beside you",
	"nothing_there": "there is nothing there to pick up",
	"too_heavy": "it is too heavy to lift or throw",
	"not_carried": "you aren't carrying one",
	"out_of_range": "that's more than 5 tiles away",
	"no_clear_line": "you can't see that tile, so you can't aim a throw at it",
	"not_in_sight": "you can't see it from here (walls block sight; low walls don't)",
	"nothing_to_salvage": "there is nothing to strip from it (creatures must be wounded first)",
	"already_salvaged": "you already took what you could",
	"not_enough_energy": "not enough energy; it comes back each turn",
	"too_costly_for_your_soul": "that costs more energy than your Soul can channel at once",
	"not_learned": "your archetype can't do that",
	"not_a_weapon": "that isn't something you can fight with",
	"nothing_wielded": "you aren't holding a weapon",
	"no_boat": "there is no boat here to row",
	"here": "you are already here",
	"not_visited": "you haven't been there yet, so you can't find it on the map",
	"across_the_sound": "it is across the Sound: row the currach from a slip",
	"no_way": "there is no way there over land",
	"hostile_in_sight": "something hostile can see you, so you can't slip away on the map",
	"unknown_place": "that place isn't on the map",
	"no_one_there": "there is no one there to talk to",
	"they_are_dead": "they are dead",
	"cannot_talk": "it can't talk",
	"hostile": "they won't talk to you while they want to fight you",
	"not_talking": "you aren't talking to anyone",
	"not_a_choice": "you can't say that now",
	"not_for_sale": "they aren't selling that",
	"not_enough_aetherium": "you don't have enough aetherium",
	"they_cannot_afford_it": "they can't pay that much",
	"no_heart_here": "there is no heart here to claim",
	"already_claimed": "it is already claimed",
	"hostile_beside_you": "not with something hostile beside you",
}
const FACTION_NAMES := {"islanders": "Islander", "beasts": "Beast", "player": "You"}
const LIGHT_SPRITES := {"foghorn": Color("ffb35c")}

var db: ContentDB
var hero: Hero
var zone: Zone
var mode := ""  # "", "rock", "noisemaker", "archetype"
var aim_part := "torso"
var hover := Vector2i(-1, -1)
var log_lines: PackedStringArray = []
var save_path := "user://game.json"
var streams := RngStreams.new(1)
var _confirm_strike := ""  # someone not hostile: a second click on them strikes

var _camera: Camera3D
var _sprites: Dictionary = {}  # entity id -> Sprite3D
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
	var zone_id := "church_bay"
	var minute := 480
	var archetype := "breaker"
	var origin := "butcher"
	var actions := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--zone="):
			zone_id = arg.trim_prefix("--zone=")
		elif arg.begins_with("--site="):
			zone_id = arg.trim_prefix("--site=")
		elif arg.begins_with("--minute="):
			minute = int(arg.trim_prefix("--minute="))
		elif arg.begins_with("--archetype="):
			archetype = arg.trim_prefix("--archetype=")
		elif arg.begins_with("--origin="):
			origin = arg.trim_prefix("--origin=")
		elif arg.begins_with("--actions="):
			actions = arg.trim_prefix("--actions=")
		elif arg.begins_with("--shot="):
			_shot_path = arg.trim_prefix("--shot=")
	if not Zones.LAYOUTS.has(zone_id):
		zone_id = "church_bay"
	var made := Hero.create(db, "hero", "Survivor", origin, "ordinary", PackedStringArray(), "coppervein", archetype)
	if not made["ok"]:
		made = Hero.create(db, "hero", "Survivor", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")
	hero = made["hero"]
	zone = Zones.build(zone_id, hero, db, minute)
	_build_world()
	_build_ui()
	_say("You arrive. Everyone shows what they will do next: point at them to read it.")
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

	_camera = Camera3D.new()
	_camera.fov = 28
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = _reach() * 2.6
	attrs.dof_blur_far_transition = 8.0
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = 12.0
	attrs.dof_blur_near_transition = 4.0
	attrs.dof_blur_amount = 0.08
	_camera.attributes = attrs
	add_child(_camera)
	_frame_camera()

	for y in zone.grid.height:
		for x in zone.grid.width:
			_add_tile(Vector2i(x, y))

	_marks_root = Node3D.new()
	add_child(_marks_root)
	_hover_box = _flat_quad(Color(1, 1, 1, 0.18))
	add_child(_hover_box)
	_sync_sprites()


func _reach() -> float:
	return minf(VIEW_REACH, maxf(zone.grid.width, zone.grid.height))


## Frames the hero, or the whole zone when it is small.
func _frame_camera() -> void:
	var center := Vector3(zone.grid.width / 2.0 - 0.5, 0, zone.grid.height / 2.0 - 0.5)
	if maxf(zone.grid.width, zone.grid.height) > VIEW_REACH and zone.hero() != null:
		center = Vector3(zone.hero().pos.x, 0, zone.hero().pos.y)
	var offset := Vector3(1, 0, 1).normalized() * _reach() * 1.45 + Vector3(0, _reach() * 1.25, 0)
	_camera.look_at_from_position(center + offset, center, Vector3.UP)


func _add_tile(p: Vector2i) -> void:
	var terrain := zone.grid.terrain(p)
	var shade := 0.92 + 0.08 * float((p.x * 7 + p.y * 13) % 5) / 4.0  # fixed per-tile variation, not random
	var height := TILE_TOP
	var color := Color("5a5852")
	match terrain:
		TileGrid.WALL:
			height = WALL_H
			color = Color("3b3d44")
			if p.x == zone.grid.width - 1 or p.y == zone.grid.height - 1:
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


## A sprite for every entity with a Render part, made the first time it is seen.
func _sync_sprites() -> void:
	for eid: String in zone.entities:
		if _sprites.has(eid):
			continue
		var render := (zone.entities[eid] as Entity).get_part("Render") as Render
		if render == null:
			continue
		var s := Sprite3D.new()
		s.texture = PixelSprites.texture(render.sprite)
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.pixel_size = 0.065
		s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		s.shaded = true
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.offset = Vector2(0, s.texture.get_height() / 2.0)
		add_child(s)
		_sprites[eid] = s
		if eid == zone.hero_id:
			_add_light(s, Color("6fe3e0"), 1.6, 4.0, 1.4)
		elif LIGHT_SPRITES.has(render.sprite):
			_add_light(s, LIGHT_SPRITES[render.sprite], 1.2, 3.5, 1.0)


func _add_light(s: Sprite3D, color: Color, energy: float, reach: float, height: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.position = Vector3(0, height, 0)
	s.add_child(lamp)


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
	_ui_hover = _label(layer, Vector2(890, 120), 14)
	_ui_hover.custom_minimum_size = Vector2(360, 0)
	_ui_hover.autowrap_mode = TextServer.AUTOWRAP_WORD
	_ui_actions = _label(layer, Vector2(16, 650), 14)
	_ui_log = _label(layer, Vector2(16, 170), 13)
	_ui_log.custom_minimum_size = Vector2(600, 0)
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
	_sync_sprites()
	var powers := _powers()
	for eid: String in _sprites:
		var s: Sprite3D = _sprites[eid]
		var e: Entity = zone.entities.get(eid)
		s.visible = e != null and e.pos != Zone.CARRIED and zone.is_alive(e)
		if s.visible:
			s.position = _world(e.pos)
			s.modulate = Color(1, 0.75, 0.75) if powers != null and powers.marks.has(eid) else Color.WHITE
	for child in _marks_root.get_children():
		child.queue_free()
	for eid in zone.actors():
		var it := zone.intent_of(eid)
		match str(it.get("kind", "")):
			"melee":
				var target: Entity = zone.entities.get(str(it["target"]))
				if target != null:
					_mark_tile(target.pos, Color(0.9, 0.2, 0.15, 0.55))
			"ranged":
				for t: Vector2i in it["tiles"]:
					_mark_tile(t, Color(0.95, 0.45, 0.1, 0.55))
			"move", "flee":
				_mark_tile(it["step"], Color(0.95, 0.85, 0.4, 0.25))
	var throw := _throw_preview()
	if bool(throw.get("ok", false)):
		_mark_tile(throw["land"], Color(0.4, 0.9, 1.0, 0.45))
	var names := PackedStringArray()
	for eid in zone.timeline(8):
		names.append(_name(eid))
	_ui_order.text = "Next to act:  " + "  >  ".join(names)
	_ui_status.text = _status_text()
	_ui_actions.text = _actions_text()
	_ui_log.text = "\n".join(log_lines.slice(maxi(0, log_lines.size() - 5)))
	_ui_hover.text = _hover_text()
	_hover_box.visible = zone.grid.in_bounds(hover)
	if _hover_box.visible:
		_hover_box.position = _world(hover) + Vector3(0, 0.02, 0)
	if _camera != null:
		_frame_camera()


func _mark_tile(p: Vector2i, color: Color) -> void:
	var q := _flat_quad(color)
	q.position = _world(p) + Vector3(0, 0.015, 0)
	_marks_root.add_child(q)


func _powers() -> SystemPowers:
	return zone.hero().get_part("SystemPowers") as SystemPowers if zone.hero() != null else null


func _clock() -> String:
	var m := zone.minute_of_day()
	return "%02d:%02d" % [m / 60, m % 60]


func _carried_count(blueprint: String) -> int:
	var n := 0
	for item_id in (zone.hero().get_part("Inventory") as Inventory).items:
		if (zone.entities[item_id] as Entity).blueprint == blueprint:
			n += 1
	return n


func _status_text() -> String:
	var h := zone.hero()
	var body := (h.get_part("Anatomy") as Anatomy).body
	var parts := PackedStringArray()
	for part_id: String in body.parts:
		var part: BodyPart = body.parts[part_id]
		parts.append("%s %d/%d%s" % [part_id.replace("_", " "), part.hp, part.max_hp, " (crippled)" if part.is_crippled() else ""])
	var powers := _powers()
	var lines := PackedStringArray([
		"%s    %s, level %d %s    XP %d (next level at %d)" % [_clock(), hero.display_name, hero.level, db.options[hero.archetype_id].display_name, hero.xp, hero.level * Hero.XP_PER_LEVEL],
		"Energy %d/%d (+%d each turn)" % [powers.energy, powers.max_energy, powers.restored],
		"Body: " + ", ".join(parts),
		"Aiming at: %s    Rocks %d, noisemakers %d" % [aim_part.replace("_", " "), _carried_count("rock"), _carried_count("noisemaker")],
	])
	if not zone.is_alive(h):
		lines.append("YOU HAVE DIED.")
	return "\n".join(lines)


func _actions_text() -> String:
	var verb: String = {"breaker": "Hold (3 energy)", "wildcaller": "Mark (4 energy)", "artificer": "Salvage (2 energy)"}.get(hero.archetype_id, "-")
	var now: String = {"": "Click a tile beside you to step, someone beside you to strike, or your tile to pick up.",
		"rock": "Throw a rock: click a tile in sight within 5.",
		"noisemaker": "Throw a noisemaker: click a tile. Sound hunters go to it.",
		"archetype": "%s: click a target." % verb}[mode]
	return "%s\n[1-6] aim at a part of who you point at  [R] rock  [N] noisemaker  [A] %s  [Space] wait  [Esc] cancel" % [now, verb]


## How someone feels about you, in one word.
func _attitude(e: Entity) -> String:
	if Factions.hostile(zone, e, zone.hero()):
		return "hostile"
	if Factions.feeling(zone, e, zone.hero()) >= 50:
		return "friendly"
	return "wary"


## In a throw mode: where the carried item would land if thrown at the hovered tile.
func _throw_preview() -> Dictionary:
	if (mode != "rock" and mode != "noisemaker") or not zone.grid.in_bounds(hover):
		return {}
	return zone.throw_preview(_carried_id(mode), hover)


func _hover_text() -> String:
	if not zone.grid.in_bounds(hover):
		return "Point at a tile, a person, a creature or yourself to see what it is."
	var lines := PackedStringArray([TERRAIN_HELP.get(zone.grid.terrain(hover), "")])
	var throw := _throw_preview()
	if not throw.is_empty():
		if not bool(throw["ok"]):
			lines.append("Can't throw there: %s." % REASONS.get(str(throw["reason"]), str(throw["reason"])))
		else:
			var what := "Your %s lands here" % mode if throw["land"] == hover else "Your %s stops short, at %d,%d" % [mode, throw["land"].x, throw["land"].y]
			if str(throw["hit"]) != "":
				what += ", hitting %s in the head for %d (armour doesn't stop a throw)" % [_name(str(throw["hit"])), int(throw["damage"])]
			lines.append(what + ".")
	var items := PackedStringArray()
	for eid in zone.at(hover):
		var e: Entity = zone.entities[eid]
		var anatomy := e.get_part("Anatomy") as Anatomy
		if anatomy == null:
			var physics := e.get_part("Physics") as Physics
			if physics != null and physics.solid:
				lines.append("")
				lines.append("%s. Blocks the way. An Artificer can salvage it." % zone.name_of(eid))
			else:
				items.append(zone.name_of(eid))
			continue
		if not zone.is_alive(e):
			items.append("the body of %s" % zone.name_of(eid))
			continue
		lines.append("")
		var speed := e.get_part("Speed") as Speed
		lines.append("%s  (quickness %d, move speed %d)" % [_name(eid), speed.quickness, speed.move_speed])
		var desc := e.get_part("Description") as Description
		if desc != null and desc.text != "" and eid != zone.hero_id:
			lines.append(desc.text)
		if eid != zone.hero_id:
			var faction := Factions.faction_of(zone, e)
			lines.append("%s: %s" % [FACTION_NAMES.get(faction, faction.capitalize()), _attitude(e)])
		for part_id: String in anatomy.body.parts:
			var part: BodyPart = anatomy.body.parts[part_id]
			var av := Combat.armor_value(e, part_id)
			lines.append("  %s %d/%d%s" % [part_id.replace("_", " "), part.hp, part.max_hp, "  AV %d" % av if av > 0 else ""])
		if eid == zone.hero_id:
			continue
		lines.append("Next: " + zone.describe_intent(eid))
		var it := zone.intent_of(eid)
		if it.has("activity") and (str(it["kind"]) != "wait" or bool(it.get("blocked", false))):
			lines.append("Their day: %s." % it["activity"])
		lines.append("Your blow: " + Combat.explain(zone, zone.hero(), e, aim_part))
		var powers := _powers()
		if powers != null and powers.marks.has(eid):
			lines.append("Marked: your next hit on it does 2 more.")
	if not items.is_empty():
		lines.append("")
		lines.append("On the ground: " + ", ".join(items) + ".")
	if not zone.grid.can_see(zone.hero().pos, hover):
		lines.append("You cannot see this tile from where you stand.")
	return "\n".join(lines)


func _name(eid: String) -> String:
	if eid == zone.hero_id:
		return "You"
	var tail := eid.get_slice("_", eid.get_slice_count("_") - 1)
	var suffix := tail if tail.is_valid_int() and eid.contains("_") else ""
	return ("%s %s" % [zone.name_of(eid), suffix]).strip_edges()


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
				_aim(event.keycode - KEY_1)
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
				_confirm_strike = ""
			KEY_F5:
				_say("Saved." if save_game(save_path) == OK else "Can't: the save failed; the old save is untouched.")
			KEY_F9:
				if not load_game(save_path):
					_say("Can't: there is no save to load, or it is damaged.")
		_refresh()


## Aim at the n-th part of the creature under the pointer (its own body's list).
func _aim(n: int) -> void:
	var target := _creature_at(hover)
	var body := (target.get_part("Anatomy") as Anatomy).body if target != null else (zone.hero().get_part("Anatomy") as Anatomy).body
	var keys := body.parts.keys()
	if n < keys.size():
		aim_part = str(keys[n])


func _creature_at(p: Vector2i) -> Entity:
	for eid in zone.at(p):
		var e: Entity = zone.entities[eid]
		if eid != zone.hero_id and e.has_part("Anatomy") and zone.is_alive(e):
			return e
	return null


func _tile_under(screen: Vector2) -> Vector2i:
	var origin := _camera.project_ray_origin(screen)
	var dir := _camera.project_ray_normal(screen)
	if absf(dir.y) < 0.0001:
		return Vector2i(-1, -1)
	var t := (TILE_TOP - origin.y) / dir.y
	var p := origin + dir * t
	return Vector2i(roundi(p.x), roundi(p.z))


func _carried_id(blueprint: String) -> String:
	for item_id in (zone.hero().get_part("Inventory") as Inventory).items:
		if (zone.entities[item_id] as Entity).blueprint == blueprint:
			return item_id
	return blueprint


func _loose_item_at(p: Vector2i) -> String:
	for eid in zone.at(p):
		if Zone.is_light(zone.entities[eid]):
			return eid
	return ""


func _click(p: Vector2i) -> void:
	if not zone.grid.in_bounds(p):
		return
	var creature := _creature_at(p)
	match mode:
		"rock", "noisemaker":
			_do({"type": "throw", "item": _carried_id(mode), "to": p})
		"archetype":
			var verb: String = {"wildcaller": "mark", "artificer": "salvage"}.get(hero.archetype_id, "")
			var target := creature.id if creature != null else (zone.at(p)[0] if not zone.at(p).is_empty() else "")
			_do({"type": verb, "target": target})
		_:
			var item := _loose_item_at(p)
			if creature != null and not Factions.hostile(zone, creature, zone.hero()) and _confirm_strike != creature.id and TileGrid.is_adjacent(p, zone.hero().pos):
				_confirm_strike = creature.id
				_say("%s isn't hostile. Click them again to strike anyway; they will remember it." % _name(creature.id))
			elif creature != null:
				_confirm_strike = ""
				_do({"type": "strike", "target": creature.id, "part": aim_part})
			elif item != "" and (p == zone.hero().pos or TileGrid.is_adjacent(p, zone.hero().pos)):
				_do({"type": "pick_up", "item": item})
			else:
				_do({"type": "step", "to": p})
	_refresh()


func _do(action: Dictionary) -> void:
	var before := zone.deeds.entries.size()
	var result := zone.act(action)
	if not result["ok"]:
		_say("Can't: %s." % REASONS.get(str(result["reason"]), str(result["reason"]).replace("_", " ")))
		return
	mode = ""
	if str(action["type"]) == "pick_up":
		_say("You pick up the %s." % zone.name_of(str(action["item"])).to_lower())
	for i in range(before, zone.deeds.entries.size()):
		var d: Dictionary = zone.deeds.entries[i]
		var whom := "you" if str(d["target"]) == zone.hero_id else _name(str(d["target"]))
		match str(d["type"]):
			"hero_struck":
				if int(d["pens"]) == 0:
					_say("Your blow glances off %s's %s: its armour turns it." % [_name(str(d["target"])), str(d["part"]).replace("_", " ")])
				else:
					_say("You hit %s in the %s for %d." % [_name(str(d["target"])), str(d["part"]).replace("_", " "), int(d["damage"])])
			"enemy_struck":
				_say("%s hits %s in the %s for %d." % [_name(str(d["actor"])), whom, str(d["part"]).replace("_", " "), int(d["damage"])])
			"enemy_missed":
				_say("%s strikes at an empty tile." % _name(str(d["actor"])))
			"killed":
				_say("%s %s." % [whom.capitalize() if whom == "you" else whom, "die" if whom == "you" else "falls"])
			"critical":
				_say("CRITICAL CONDITION. The next blow to a vital part kills you.")
			"marked":
				_say("You mark %s." % _name(str(d["target"])))
			"lured":
				_say("%s goes after the noise." % _name(str(d["target"])))
			"salvaged":
				_say("You strip something useful from %s." % _name(str(d["target"])))
			"thrown":
				var item := str(d["item"])
				if str(d["hit"]) != "":
					_say("Your %s hits %s." % [item, _name(str(d["hit"]))])
				else:
					_say("Your %s lands." % item + (" It clatters." if item == "noisemaker" else ""))


## Saves the hero and this zone. Returns OK or the error; a failed write keeps the old save.
func save_game(path: String) -> Error:
	return SaveStore.save_game(path, hero, streams, zone)


## Loads the hero and their zone and redraws. False if there is no usable save.
func load_game(path: String) -> bool:
	var loaded := SaveStore.load_game(path, db)
	if not loaded["ok"] or loaded["zone"] == null:
		return false
	hero = loaded["hero"]
	streams = loaded["rng"]
	zone = loaded["zone"]
	for child in get_children():
		child.queue_free()
	_sprites.clear()
	_build_world()
	_build_ui()
	_say("Loaded.")
	_refresh()
	return true


## Dev only: "step:3,2;strike:system_ram;wait:30;throw:noisemaker:4,5;mark:seal_bull;hold;
## part:leg_l;hover:6,11;hover_on:cathal;place:system_ram:9,11" (place is staging for captures only).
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
				_do({"type": "throw", "item": _carried_id(bits[1]), "to": Vector2i(int(xy[0]), int(xy[1]))})
			"mark", "salvage", "pick_up":
				_do({"type": bits[0], "target": bits[1], "item": bits[1]})
			"wait":
				for i in (int(bits[1]) if bits.size() > 1 else 1):
					_do({"type": "wait"})
			"hover":
				var xy := bits[1].split(",")
				hover = Vector2i(int(xy[0]), int(xy[1]))
			"hover_on":
				hover = (zone.entities[bits[1]] as Entity).pos
			"part":
				aim_part = bits[1]
			"place":
				var xy := bits[2].split(",")
				(zone.entities[bits[1]] as Entity).pos = Vector2i(int(xy[0]), int(xy[1]))
				zone.plan_all()
			_:
				_do({"type": bits[0]})
