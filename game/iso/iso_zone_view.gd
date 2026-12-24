extends Node3D
## The isometric view of the world, HD-2D style: block tiles in a lit 3D world, pixel
## billboards, depth of field and glow. Reads the World's active zone and forwards input only.
##
## Mouse: left-click a tile beside you to step there (off an open edge to walk to the next
## place), a creature beside you to strike it, a person beside you to talk, your own tile or
## one beside you to pick up what lies there, the currach beside you to row across the Sound,
## a carved stone beside you to examine it, and the heart you stand on to claim it.
## Keys: 1-6 aim at a part of the creature under the pointer (1-9 pick a choice while talking),
## R throw a rock, N throw a noisemaker, A use your archetype action (Mark, Hold or Salvage),
## X strike someone who isn't hostile, W wield or put away your best weapon, F take up and
## aim a sling or bow, L load it, M the world map,
## S search, Space wait, Esc cancel, F5 save, F9 load.
## Dev flags after "--": --zone=<id> (alias --site=) --minute=<0-1439> --archetype=<id>
## --origin=<id> --actions=<step:x,y;strike:id;wait:30;talk:id;choose:id;...> --shot=path.png

const TILE_TOP := 0.2
const WALL_H := 1.4
const LOW_WALL_H := 0.55
const TIMBER_WALL_H := 0.8
const HOVER_REASONS := 3  # reasons for a feeling shown on hover; the rest are counted
const VIEW_REACH := 15.0  # tiles framed around the hero
const TERRAIN_HELP := {
	TileGrid.FLOOR: "Ground. One move to cross.",
	TileGrid.WALL: "Wall. Blocks movement and sight.",
	TileGrid.LOW_WALL: "Low wall. Blocks movement, but you can see and throw over it.",
	TileGrid.WATER: "Flooded tiles. Two moves to wade through.",
	TileGrid.RUBBLE: "Rubble. Two moves to climb across.",
	TileGrid.DEEP_WATER: "Deep water. Too deep to wade; you can see and throw across it.",
	TileGrid.TIMBER_WALL: "Timber wall. Blocks movement and sight; it can be broken.",
	TileGrid.DOORWAY: "Doorway. An open way through a timber wall.",
}
## Plain words for every refusal the rules can give.
const REASONS := {
	"not_your_place": "you can build only where you claimed a place of power's heart",
	"occupied": "something is already there",
	"needs_glow": "it must stand in the heart's glow",
	"not_in_glow": "it must stand outside the heart's glow",
	"lacks_materials": "you lack the materials",
	"no_such_building": "there is no such building",
	"not_a_building": "that isn't a building",
	"not_yours": "it isn't yours",
	"no_bed_here": "there is no bed there",
	"no_free_bed": "every bed there is taken",
	"no_hero": "you are dead",
	"not_lit": "the torch isn't lit (T lights it)",
	"wont_dent": "your weapon won't dent it (axes and picks add 2 PV against walls)",
	"not_a_wall": "there is no wall there",
	"missing_materials": "you lack the materials",
	"unknown_recipe": "you don't know how",
	"already_modded": "it already has that mod",
	"too_many_mods": "it already has 3 mods",
	"mod_does_not_fit": "that mod doesn't fit it",
	"nothing_to_take": "it doesn't come apart into anything useful",
	"not_a_storm_glass": "that isn't a storm glass",
	"no_charge": "the storm glass is spent; it fills again at dawn",
	"out_of_sight": "you can't see that tile",
	"overburdened": "you carry too much to move; drop something from your pack (I)",
	"no_container": "there is nothing there to open",
	"not_in_it": "that isn't in there",
	"not_wearable": "that isn't something you can wear",
	"no_free_slot": "you're already wearing something there; take it off first",
	"no_slot": "you have nowhere to wear that",
	"already_worn": "you're already wearing that",
	"not_worn": "you aren't wearing that",
	"not_a_light": "that doesn't give light",
	"burnt_out": "that torch has burnt out",
	"not_a_lure": "that makes no sound you can send",
	"not_a_container": "that doesn't hold liquid",
	"empty": "it's empty",
	"nothing_to_fill": "there's nothing there to fill it with",
	"holds_another_liquid": "it already holds something else; pour it out first",
	"full": "it's already full",
	"too_far": "that's too far away",
	"out_of_bounds": "that's off the map",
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
	"out_of_missile_range": "that's beyond your sling or bow's range",
	"no_clear_shot": "you can't see that tile, so you have no clear shot",
	"not_in_sight": "you can't see it from here (walls block sight; low walls don't)",
	"rooted_recently": "you rooted it not long ago; it shakes roots off for 20 turns",
	"no_mark": "it carries no Mark of yours to burst; Mark it first",
	"not_exposed": "it is squared up to you: flank it, daze it, or catch it unaware",
	"no_room": "there is no free tile beside you",
	"no_light": "a lens needs daylight, or a light where you stand",
	"not_offered": "that class is not on offer yet",
	"not_earned": "you have not earned that class yet",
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
	"no_hand": "you have no hand left to hold it",
	"no_missile_weapon": "you aren't holding a sling or a bow",
	"not_loaded": "it isn't loaded: reload first",
	"already_loaded": "it is already loaded",
	"no_ammo": "you have nothing it can shoot",
	"hostile_in_sight": "something hostile is in sight, so you can't slip away on the map",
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
	"will_not_trade": "they won't deal with you",
	"no_heart_here": "there is no heart here to claim",
	"already_claimed": "it is already claimed",
	"hostile_beside_you": "not with something hostile beside you",
}
const FACTION_NAMES := {"islanders": "Islander", "mainlanders": "Mainlander", "beasts": "Beast", "player": "You"}
const LIGHT_SPRITES := {"foghorn": Color("ffb35c")}

var db: ContentDB
var hero: Hero
var world: World
var zone: Zone  # world.active, kept in step after every crossing
var mode := ""  # "", "rock", "noisemaker", "archetype", "attack"
var talk_view: Dictionary = {}  # the open conversation (Talk.view), or {}
var map_open := false
var pack_open := false  # the pack panel (I): what you carry, what you can make, a chest beside you
var pack_item := ""  # the item whose actions the pack panel shows, or "" for the list
var build_open := false  # the build panel (K): every building, its cost and what it unlocks
var build_kind := ""  # in build mode: the kind chosen, placed by clicking a tile beside you
var build_turn := 0  # in build mode: quarter turns clockwise (R)
var _mouse := Vector2(-1, -1)  # where the pointer last was, so the hover follows it when the camera moves
var aim_part := "torso"
var hover := Vector2i(-1, -1)
var log_lines: PackedStringArray = []
var save_path := "user://save"
var legacy_save_path := "user://game.json"  # where Q3 kept its single-file save
var streams := RngStreams.new(1)
var world_seed := 0  # the next new game's seed; 0 picks a fresh one (--seed=N sets it)
var journal_open := false  # the journal (J): what you know of the old world, oldest first
var class_open := false  # the System panel (V at the level 5 gate): the classes on offer
var class_shown := false  # the panel opened once by itself when the gate was reached
var journal_page := 0
var _confirm_strike := ""  # someone not hostile: a second click on them strikes

const POOL_COLORS := {"water": Color(0.35, 0.6, 0.85), "seawater": Color(0.3, 0.55, 0.75), "lamp_oil": Color(0.55, 0.45, 0.15), "blood": Color(0.5, 0.08, 0.08)}
var pour_item := ""  # the container P has chosen
var _sun: DirectionalLight3D
var _env: Environment
var _camera: Camera3D
var _sprites: Dictionary = {}  # entity id -> Sprite3D
var _marks_root: Node3D
var _hover_box: MeshInstance3D
var _ui_status: Label
var _ui_order: Label
var _ui_hover: Label
var _ui_actions: Label
var _ui_log: Label
var _ui_panel: PanelContainer  # the talk and map panel
var _ui_panel_text: Label
var _ui_panel_buttons: VBoxContainer
var _shot_path := ""
var preset_hero: Hero = null  # set by the creation screen before the view enters the tree
var resume_from := ""  # set by the creation screen's Continue: a save folder to load instead


func _ready() -> void:
	db = ContentDB.load_default()
	var zone_id := Zones.START_ZONE
	var minute := Zones.START_MINUTE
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
		elif arg.begins_with("--seed="):
			world_seed = int(arg.trim_prefix("--seed="))
	if resume_from != "" and load_game(resume_from):
		save_path = resume_from
	elif preset_hero != null:
		start_with(preset_hero, zone_id, minute)
	else:
		start(zone_id, minute, archetype, origin)
	if actions != "":
		_apply_dev_actions(actions)
	_refresh()
	if _shot_path != "":
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_path)
		get_tree().quit()


## Closing the window saves the game first, as Qud does; a failed write keeps the old save.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and world != null:
		save_game(save_path)


## Starts a new game in `zone_id` at `minute` (the harbour at 07:50 by default).
func start(zone_id: String, minute: int, archetype := "breaker", origin := "butcher") -> void:
	if not Zones.LAYOUTS.has(zone_id):
		zone_id = Zones.START_ZONE
	var made := Hero.create(db, "hero", "Survivor", origin, "ordinary", PackedStringArray(), "coppervein", archetype)
	if not made["ok"]:
		made = Hero.create(db, "hero", "Survivor", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")
	start_with(made["hero"], zone_id, minute)


## Starts a new game with a survivor already made (by the creation screen).
func start_with(survivor: Hero, zone_id: String, minute: int) -> void:
	if not Zones.LAYOUTS.has(zone_id):
		zone_id = Zones.START_ZONE
	hero = survivor
	# Every new game writes its own past (generated histories): a fresh seed unless one is given.
	var seed_value := world_seed if world_seed != 0 else fresh_seed()
	streams = RngStreams.new(seed_value)
	world = World.new_game(hero, db, zone_id, minute, seed_value)
	zone = world.active
	log_lines = PackedStringArray()
	_rebuild()
	for d: Dictionary in zone.deeds.of_type("the_light"):
		_say(str(d["text"]))
	_say("Everyone shows what they will do next: point at them to read it.")
	_refresh()


## A thing's name in a sentence: a relic's own name as it is ("Yuychuiy (reinforced)"), anything
## else in lower case after "a" or "the".
func _thing_words(z: Zone, eid: String, article: String) -> String:
	var e: Entity = z.entities.get(eid)
	if e != null and e.has_part("Relic"):
		return z.name_of(eid)
	var name := z.name_of(eid).to_lower()
	return _a(name) if article == "a" else "the " + name


## A new world seed: the clock's seconds and microseconds, mixed, kept positive and non-zero.
static func fresh_seed() -> int:
	var mixed := hash("%d:%d" % [int(Time.get_unix_time_from_system()), Time.get_ticks_usec()])
	return maxi(1, absi(mixed) % 2000000000)


## Rebuilds the 3D scene and the UI for the active zone (after a crossing or a load).
func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_sprites.clear()
	talk_view = {}
	map_open = false
	_build_world()
	_build_ui()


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
	_env = env
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color("ffd9a8")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-55, -35, 0)
	add_child(sun)
	_sun = sun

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
		TileGrid.TIMBER_WALL:
			height = TIMBER_WALL_H
			color = Color("6a4a2e")
			if p.x == zone.grid.width - 1 or p.y == zone.grid.height - 1:
				height = 0.35
		TileGrid.DOORWAY:
			height = TILE_TOP + 0.03
			color = Color("7a5a3a")
	if terrain == TileGrid.FLOOR and Buildings.in_glow(zone, p):
		color = Color("6d7a4e")  # the heart's glow: warm green-gold ground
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
	_ui_actions = _label(layer, Vector2(16, 628), 14)
	_ui_log = _label(layer, Vector2(16, 170), 13)
	_ui_log.custom_minimum_size = Vector2(600, 0)
	_ui_log.autowrap_mode = TextServer.AUTOWRAP_WORD
	_ui_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.12, 0.92)
	style.border_color = Color("6fe3e0")
	style.set_border_width_all(1)
	style.set_content_margin_all(10)
	_ui_panel.add_theme_stylebox_override("panel", style)
	_ui_panel.position = Vector2(16, 250)
	_ui_panel.custom_minimum_size = Vector2(540, 0)
	var box := VBoxContainer.new()
	_ui_panel.add_child(box)
	_ui_panel_text = Label.new()
	_ui_panel_text.add_theme_font_size_override("font_size", 15)
	_ui_panel_text.add_theme_color_override("font_color", Color("e6dcc4"))
	_ui_panel_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_ui_panel_text.custom_minimum_size = Vector2(520, 0)
	box.add_child(_ui_panel_text)
	_ui_panel_buttons = VBoxContainer.new()
	box.add_child(_ui_panel_buttons)
	_ui_panel.visible = false
	layer.add_child(_ui_panel)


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
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE  # text only: clicks and pointing reach the map
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color("e6dcc4"))
	panel.add_child(l)
	layer.add_child(panel)
	return l


func _refresh() -> void:
	if _camera != null:
		_frame_camera()
		if _mouse.x >= 0:
			hover = _tile_under(_mouse)
	_sync_sprites()
	var powers := _powers()
	for eid: String in _sprites:
		var s: Sprite3D = _sprites[eid]
		var e: Entity = zone.entities.get(eid)
		s.visible = e != null and e.pos != Zone.CARRIED and zone.is_alive(e) and not zone.is_hidden(e) and makes_out(e)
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
	for p: Vector2i in zone.pools:
		var tint: Color = POOL_COLORS.get(Liquids.main(zone, p), Color(0.5, 0.5, 0.5))
		tint.a = clampf(0.25 + float(Liquids.drams(zone, p)) / 200.0, 0.25, 0.7)
		_mark_tile(p, tint)
	for p: Vector2i in zone.heat:
		if Fire.burning(zone, p):
			_mark_tile(p, Color(1.0, 0.45, 0.1, 0.75))
	for e: Entity in zone.entities.values():
		if e.pos != Zone.CARRIED and Fire.is_burning(e) and makes_out(e):
			_mark_tile(e.pos, Color(1.0, 0.3, 0.05, 0.6))
	_shade_night()
	if mode == "build" and build_kind != "" and zone.hero() != null and zone.grid.in_bounds(hover):
		var plan := Buildings.preview(zone, zone.hero(), build_kind, hover, build_turn)
		for t: Vector2i in plan["tiles"]:
			_mark_tile(t, Color(0.45, 0.8, 1.0, 0.5) if bool(plan["ok"]) else Color(0.95, 0.35, 0.3, 0.5))
	var throw := _throw_preview()
	if bool(throw.get("ok", false)):
		_mark_tile(throw["land"], Color(0.4, 0.9, 1.0, 0.45))
	var bolt := _bolt_preview()
	if bool(bolt.get("ok", false)):
		for t: Vector2i in bolt["tiles"]:
			_mark_tile(t, Color(0.75, 0.85, 1.0, 0.5))
	var names := PackedStringArray()
	for eid in zone.timeline(8):
		names.append(_name(eid))
	_ui_order.text = "Next to act:  " + "  >  ".join(names)
	_ui_status.text = _status_text()
	_ui_actions.text = _actions_text()
	_ui_log.text = "\n".join(log_lines.slice(maxi(0, log_lines.size() - 5)))
	_ui_hover.text = _hover_text()
	_refresh_panel()
	_hover_box.visible = zone.grid.in_bounds(hover)
	if _hover_box.visible:
		_hover_box.position = _world(hover) + Vector3(0, 0.02, 0)


## Dusk and night (Q6): the sun dims and turns blue, and every tile the hero can't make out
## (outside light, past the dark's cap) is shaded. Torchlight shows as warm tiles.
func _shade_night() -> void:
	var phase := Light.phase(zone.minute_of_day())
	if _sun != null:
		_sun.light_energy = {"day": 1.1, "dusk": 0.45, "night": 0.12}[phase]
		_sun.light_color = Color("ffd9a8") if phase == "day" else Color("8fa6d6")
	if _env != null:
		_env.ambient_light_energy = {"day": 0.55, "dusk": 0.35, "night": 0.2}[phase]
	if phase == "day" or zone.hero() == null:
		return
	var h := zone.hero()
	for y in zone.grid.height:
		for x in zone.grid.width:
			var p := Vector2i(x, y)
			if Light.is_lit(zone, p):
				_mark_tile(p, Color(1.0, 0.7, 0.3, 0.12))
			elif TileGrid.distance(h.pos, p) > Light.sight_to(zone, h, p, Zone.SIGHT_RADIUS):
				_mark_tile(p, Color(0.02, 0.03, 0.08, 0.55))


func _mark_tile(p: Vector2i, color: Color) -> void:
	var q := _flat_quad(color)
	q.position = _world(p) + Vector3(0, 0.015, 0)
	_marks_root.add_child(q)


func _powers() -> SystemPowers:
	return zone.hero().get_part("SystemPowers") as SystemPowers if zone.hero() != null else null


func _clock() -> String:
	var m := zone.minute_of_day()
	var phase := Light.phase(m)
	return "%02d:%02d%s" % [m / 60, m % 60, "" if phase == "day" else " (%s)" % phase]


func _carried_count(blueprint: String) -> int:
	var n := 0
	for item_id in (zone.hero().get_part("Inventory") as Inventory).items:
		if (zone.entities[item_id] as Entity).blueprint == blueprint:
			n += 1
	return n


## " (crippled)", " (scarred)" or "" after a body part's points.
func _wound_words(part: BodyPart) -> String:
	if part.is_crippled():
		return " (crippled)"
	return " (scarred)" if part.wounds.has("scar") else ""


## A compass word for `to` seen from `from` on the grid (north is up the map's left side).
func _direction(from: Vector2i, to: Vector2i) -> String:
	var d := to - from
	var ns := "north" if d.y < 0 else ("south" if d.y > 0 else "")
	var ew := "west" if d.x < 0 else ("east" if d.x > 0 else "")
	return "to the " + (ns + "-" + ew if ns != "" and ew != "" else ns + ew) if ns != "" or ew != "" else "beside you"


func _status_text() -> String:
	var h := zone.hero()
	var body := (h.get_part("Anatomy") as Anatomy).body
	var parts := PackedStringArray()
	for part_id: String in body.parts:
		var part: BodyPart = body.parts[part_id]
		parts.append("%s %d/%d%s" % [part_id.replace("_", " "), part.hp, part.max_hp, _wound_words(part)])
	var powers := _powers()
	var lines := PackedStringArray([
		"%s    %s, level %d %s    XP %d (%s)" % [_clock(), hero.display_name, hero.level, ("%s (%s)" % [(db.classes[hero.class_id] as ClassDef).display_name, db.options[hero.archetype_id].display_name]) if db.classes.has(hero.class_id) else db.options[hero.archetype_id].display_name, hero.xp, "held at level %d: choose your class (V)" % hero.level if hero.at_class_gate() else "next level at %d" % (hero.level * Hero.XP_PER_LEVEL)],
		"Energy %d/%d (+%d each turn)" % [powers.energy, powers.max_energy, powers.restored],
		"Body: " + ", ".join(parts),
		"Aiming at: %s    Carrying %d of %d lb%s    Aetherium %d    %s" % [aim_part.replace("_", " "), zone.carried_weight(h), zone.carry_capacity(h), " (too much to move)" if zone.overburdened(h) else "", Trade.aetherium(zone, h), _wielding_text(h)],
	])
	if Stealth.sneaking(h):
		lines[lines.size() - 1] += "    Sneaking"
	var quest := _quest_line()
	if quest != "":
		lines.append(quest)
	if not zone.is_alive(h):
		lines.append("YOU HAVE DIED.")
	return "\n".join(lines)


## The open quest you are on and its next step, or "".
func _quest_line() -> String:
	for quest_id: String in hero.quests:
		if Quests.done(hero, quest_id) or not db.quests.has(quest_id):
			continue
		var def: QuestDef = db.quests[quest_id]
		for step in def.steps:
			if not (hero.quests[quest_id]["steps_done"] as Array).has(step):
				return "Quest: %s. Next: %s" % [def.name, str(def.step_text.get(step, step))]
	return ""


const CLASS_AIM := {"root": "click a creature in sight.", "detonate": "click a creature you have Marked.",
	"counter": "click a creature beside you.", "flurry": "click an exposed creature beside you.",
	"burning_glass": "click a tile in sight within 5."}
const CLASS_WORDS := {"root": "Root", "detonate": "Detonate", "counter": "Counter", "flurry": "Flurry", "lamp": "Lamp", "burning_glass": "Burning glass"}


## The class action's id, or "" before a class.
func _class_action() -> String:
	var def: ClassDef = db.classes.get(hero.class_id)
	return def.actions[0] if def != null and not def.actions.is_empty() else ""


## The V key's words: the class action and its cost, or the gate.
func _class_verb() -> String:
	var action := _class_action()
	if action != "":
		return "%s (%d energy)" % [CLASS_WORDS.get(action, action), int(ClassPowers.COSTS[action])]
	return "choose your class" if hero.at_class_gate() else "class at level %d" % Hero.CLASS_GATE


## V: at the gate the System panel; with a class, its action (the lamp needs no target).
func class_key() -> void:
	if hero.at_class_gate():
		class_open = not class_open
		pack_open = false
		journal_open = false
		build_open = false
		map_open = false
		talk_view = {}
		return
	var action := _class_action()
	if action == "":
		_say("Classes come at level %d. What you do until then decides which are offered." % Hero.CLASS_GATE)
	elif action == "lamp":
		_do({"type": "lamp"})
	else:
		mode = "class"


## The System panel: every class of your archetype, what each gives, and why it is or isn't yours.
func _class_lines() -> Dictionary:
	var parts := PackedStringArray(["Level %d: choose your class. Levels wait until you do." % hero.level])
	var lines: Array = []
	for o: Dictionary in hero.class_offers(db):
		var g: PackedInt32Array = o["growth"]
		var grow := PackedStringArray()
		for i in g.size():
			if g[i] > 0:
				grow.append("%s+%d" % ["SDCER"[i], g[i]])
		var block := "%s. %s Always: %s Each level: %s. But: %s" % [o["name"], o["description"], o["passive"], " ".join(grow), o["trade_off"]]
		if bool(o["eligible"]):
			var why: PackedStringArray = o["because"]
			if not why.is_empty() and not bool(o["baseline"]):
				block += "\nEarned: " + " ".join(why)
			lines.append({"text": "Become a %s" % o["name"], "enabled": true, "class": o["id"]})
		else:
			var steps := PackedStringArray()
			for p: Dictionary in o["progress"]:
				steps.append("%s: %d of %d" % [p["label"], int(p["have"]), int(p["need"])])
			# Not earned yet: its first line and how to earn it; the whole text comes once it is offered.
			block = "%s (not yet). %s.\nTo earn it: %s (%s)" % [o["name"], str(o["description"]).get_slice(".", 0), o["hint"], "; ".join(steps)]
			lines.append({"text": "%s (not yet)" % o["name"], "enabled": false})
		parts.append(block)
	return {"text": "\n\n".join(parts), "lines": lines}


func _actions_text() -> String:
	var start_kind: String = {"breaker": "hold", "wildcaller": "mark", "artificer": "salvage"}.get(hero.archetype_id, "")
	var verb := "-" if start_kind == "" else "%s (%d energy)" % [start_kind.capitalize(), _powers().cost_of(start_kind) if _powers() != null else int(SystemPowers.COSTS[start_kind])]
	var now: String = {"": "Click a tile beside you or use the arrow keys to step (off an edge to travel), someone beside you to talk or strike, or your tile to pick up.",
		"rock": "Throw a rock: click a tile in sight within 5.",
		"noisemaker": "Throw a noisemaker: click a tile. Sound hunters go to it.",
		"whistle": "Blow the bone whistle: click a tile within 6. The sound seems to come from there.",
		"pour": _pour_words(),
		"fill": "Fill a container: click a pool or the sea on or beside you.",
		"torch": _torch_words(),
		"glass": "Storm glass: click a tile in sight within 6. Point first: it shows who the bolt would hit, you too if you stand in the water.",
		"fire": "Fire: click a tile in sight and in range. The first creature or wall on the line takes it.",
		"archetype": "%s: click a target." % verb,
		"class": "%s: %s" % [_class_verb(), CLASS_AIM.get(_class_action(), "click a target.")],
		"build": "Build: point to see where it stands (blue fits, red doesn't), R to turn it, click to build. Its edge must be beside you. Esc to stop.",
		"attack": "Strike: click someone beside you (they will remember it), a wall to break it, or your building to take it down."}[mode]
	return "%s\n[1-6] aim  [A] %s  [V] %s  [X] strike or break a wall  [W] wield  [F] fire  [L] load  [I] pack  [J] journal  [K] build  [M] map  [S] search  [Space] wait  [Shift+Space] wait an hour  [Ctrl+Space] sleep\n[Esc] cancel  [F5] save  [F9] load  [C] sneak  [T] torch  [P] pour  [G] fill  [B] whistle  [Z] storm glass  [R] rock  [N] noisemaker" % [now, verb, _class_verb()]


## How someone feels about you, in one word.
func _attitude(e: Entity) -> String:
	return Factions.attitude(zone, e, zone.hero())


## In a throw mode: where the carried item would land if thrown at the hovered tile.
func _throw_preview() -> Dictionary:
	if (mode != "rock" and mode != "noisemaker") or not zone.grid.in_bounds(hover):
		return {}
	return zone.throw_preview(_carried_id(mode), hover)


## What the class action would do on the pointed tile, or why it can't (checked by the rules).
func _class_hover(p: Vector2i) -> String:
	var kind := _class_action()
	var creature := _creature_at(p)
	var action := {"type": kind, "to": p} if kind == "burning_glass" else {"type": kind, "target": creature.id if creature != null else ""}
	var why := _powers().check(zone, kind, str(action.get("target", "")), action)
	var verb := _class_verb()
	if why != "":
		return "%s: can't here: %s." % [verb, REASONS.get(why, why.replace("_", " "))]
	match kind:
		"root":
			return "%s: %s's next action waits one more turn." % [verb, _name(creature.id)]
		"detonate":
			var names := PackedStringArray()
			for e: Entity in ClassPowers.splash(zone, zone.hero(), creature):
				names.append(_name(e.id))
			return "%s: %s takes 3%s." % [verb, _name(creature.id), (", and 1 each to " + ", ".join(names)) if not names.is_empty() else ""]
		"counter":
			return "%s: %s takes your blow plus %d held." % [verb, _name(creature.id), _powers().stored]
		"flurry":
			return "%s: two blows at %s while it is open to you." % [verb, _name(creature.id)]
		"burning_glass":
			return "%s: anything that burns here catches fire." % verb
	return verb


func _hover_text() -> String:
	if not zone.grid.in_bounds(hover):
		var beyond := _edge_leads_to(hover)
		if beyond != "":
			var text := "Beyond this edge: %s. Walk off the edge to go there." % beyond
			if world != null and zone.hero() != null and TileGrid.is_adjacent(zone.hero().pos, hover):
				for eid in world.hunters_beside():
					text += "\n%s is next to you and will follow." % _name(eid)
			return text
		return "Point at a tile, a person, a creature or yourself to see what it is."
	var lines := PackedStringArray([TERRAIN_HELP.get(zone.grid.terrain(hover), "")])
	var standing := Buildings.at(zone, hover)
	if standing != null and Buildings.piece_at(zone, hover) == null:
		lines.append("")
		lines.append(_building_words(standing))
	elif Walls.is_wall(zone, hover) and zone.hero() != null:
		lines.append(Walls.explain(zone, zone.hero(), hover) + (" Strike it (X) to break it." if bool(Walls.preview(zone, zone.hero(), hover)["ok"]) else ""))
	for d in TileGrid.NEIGHBOURS:
		var outside: Vector2i = hover + d
		if not zone.grid.in_bounds(outside) and not zone.grid.blocks_move(hover) and _edge_leads_to(outside) != "":
			lines.append("This edge leads to %s." % _edge_leads_to(outside))
			break
	if mode == "fire":
		var shot := zone.fire_preview(hover)
		if not bool(shot["ok"]):
			lines.append("Can't fire there: %s." % REASONS.get(str(shot["reason"]), str(shot["reason"]).replace("_", " ")))
		else:
			var ammo := zone.name_of((zone.held_missile(zone.hero()) as MissileWeapon).loaded).to_lower()
			if str(shot["hit"]) != "":
				var crit := ""
				if str(shot["crit"]) != "":
					crit = " (crit: %s)" % {"unaware": "they are unaware of you", "flanked": "they are flanked"}.get(str(shot["crit"]), str(shot["crit"]))
				lines.append("Your %s would hit %s in the %s for %d%s." % [ammo, _name(str(shot["hit"])), str(shot["part"]).replace("_", " "), int(shot["damage"]), crit])
			else:
				lines.append("Your %s would land at %d,%d and hit no one." % [ammo, shot["land"].x, shot["land"].y])
	if mode == "class" and zone.hero() != null:
		lines.append(_class_hover(hover))
	if mode == "build" and zone.hero() != null:
		lines.append(_build_words(hover))
	elif Buildings.in_glow(zone, hover):
		lines.append("In the heart's glow: the good ground near the place of power.")
	var bolt := _bolt_preview()
	if not bolt.is_empty():
		lines.append(_bolt_words(bolt))
	var throw := _throw_preview()
	if not throw.is_empty():
		if not bool(throw["ok"]):
			lines.append("Can't throw there: %s." % REASONS.get(str(throw["reason"]), str(throw["reason"])))
		else:
			var what := "Your %s lands here" % mode if throw["land"] == hover else "Your %s stops short, at %d,%d" % [mode, throw["land"].x, throw["land"].y]
			if str(throw["hit"]) != "":
				what += ", hitting %s in the head for %d (armour doesn't stop a throw)" % [_name(str(throw["hit"])), int(throw["damage"])]
			lines.append(what + ".")
	if zone.senses(hover):
		lines.append("You sense something here. Search (S) to look closely.")
	var pool := Liquids.describe(zone, hover)
	if pool != "" and zone.pools.has(hover):
		lines.append(pool)
	var items := PackedStringArray()
	for eid in zone.at(hover):
		var e: Entity = zone.entities[eid]
		if not makes_out(e):
			continue
		var anatomy := e.get_part("Anatomy") as Anatomy
		if anatomy == null:
			var physics := e.get_part("Physics") as Physics
			var desc_text := ""
			var thing_desc := e.get_part("Description") as Description
			if thing_desc != null:
				desc_text = thing_desc.text
			if e.has_part("Boat") or e.has_part("Sanctuary") or e.has_part("Secret"):
				lines.append("")
				lines.append("%s. %s" % [zone.name_of(eid), desc_text])
				if e.has_part("Boat") and Zones.CROSSINGS.has(zone.id):
					var crossing: Dictionary = Zones.CROSSINGS[zone.id]
					lines.append("Click it from beside it to row to %s (%d turns)." % [Zones.MAP[crossing["to"]]["name"], int(crossing["turns"])])
				var heart := e.get_part("Sanctuary") as Sanctuary
				if heart != null and heart.claimed_by != "":
					lines.append("Claimed: it is yours.")
			elif e.has_part("Building") or e.has_part("BuildingPiece"):
				lines.append("")
				lines.append(_building_words(Buildings.piece_at(zone, hover)))
			elif physics != null and physics.solid:
				lines.append("")
				var parts_words := Crafting.yield_words(zone, eid)
				lines.append("%s. %s%s" % [zone.name_of(eid), desc_text, (" " + parts_words + " Stand beside it, open the pack (I) and take it apart.") if parts_words != "" else " Blocks the way. An Artificer can salvage it."])
			else:
				var stack := e.get_part("Stack") as Stack
				items.append(zone.name_of(eid) + (" (%d)" % stack.count if stack != null else ""))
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
			lines.append("%s: %s (feeling %d)" % [FACTION_NAMES.get(faction, faction.capitalize()), _attitude(e), Factions.feeling(zone, e, zone.hero())])
			if Factions.REPUTATION_FACTIONS.has(faction) or not (e.get_part("Brain") as Brain).opinions.is_empty():
				var whys := Factions.reasons(zone, e, zone.hero())
				for why in whys.slice(0, HOVER_REASONS):
					lines.append("  " + why)
				if whys.size() > HOVER_REASONS:
					lines.append("  and %d more" % (whys.size() - HOVER_REASONS))
			if Talk.can_talk(zone, e):
				lines.append("Click them from beside them to talk; press X first to strike.")
		for part_id: String in anatomy.body.parts:
			var part: BodyPart = anatomy.body.parts[part_id]
			var av := Combat.armor_value(e, part_id, zone)
			lines.append("  %s %d/%d%s%s" % [part_id.replace("_", " "), part.hp, part.max_hp, _wound_words(part), "  AV %d" % av if av > 0 else ""])
		if not anatomy.body.severed.is_empty():
			var lost := PackedStringArray()
			for part_id in anatomy.body.severed:
				lost.append(str(Body.LIMB_WORDS.get(part_id, part_id.replace("_", " "))))
			lines.append("Lost: %s." % ", ".join(lost))
		var fx := e.get_part("Effects") as Effects
		if fx != null:
			lines.append_array(fx.describe())
		if Fire.describe(e, zone) != "":
			lines.append(Fire.describe(e, zone) + ". Step into water to put it out.")
		if eid == zone.hero_id:
			continue
		lines.append("Next: " + zone.describe_intent(eid))
		if e.has_part("Brain"):
			lines.append(_notice_line(e))
			if Factions.hostile(zone, e, zone.hero()) and not Stealth.hunting(e, zone.hero_id):
				lines.append("It hasn't noticed you.")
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


## Whether the hero can make out a creature: always by day (as before Q6); at dusk and night
## only within their sight in the dark, or on a lit tile, and in their line of sight.
func makes_out(e: Entity) -> bool:
	var h := zone.hero()
	if h == null or e == h or not e.has_part("Brain") or Light.phase(zone.minute_of_day()) == "day":
		return true
	return TileGrid.distance(h.pos, e.pos) <= Light.sight_to(zone, h, e.pos, Zone.SIGHT_RADIUS) and zone.grid.can_see(h.pos, e.pos)


## "Notices you within 6 tiles (4 while you sneak)." for a creature under the pointer.
func _notice_line(e: Entity) -> String:
	var h := zone.hero()
	var now := Stealth.notice_range(zone, e, h)
	if Stealth.sneaking(h):
		return "Notices you within %d tile%s (sneaking)." % [now, "" if now == 1 else "s"]
	var hushed := Stealth.notice_range(zone, e, h, 1)
	return "Notices you within %d tile%s (%d while you sneak)." % [now, "" if now == 1 else "s", hushed]


## P: choose a container to pour (P again for the next one), then click a tile beside you.
func pour_key() -> void:
	var options := PackedStringArray()
	for item_id in (zone.hero().get_part("Inventory") as Inventory).items:
		var held := (zone.entities[item_id] as Entity).get_part("LiquidContainer") as LiquidContainer
		if held != null and held.drams > 0:
			options.append(item_id)
	if options.is_empty():
		_say("Can't: you carry nothing to pour.")
		return
	var at := options.find(pour_item)
	pour_item = options[(at + 1) % options.size()] if mode == "pour" and at >= 0 else options[0]
	mode = "pour"


## T: light your torch and choose where to put it: your tile or one beside you sets it alight,
## further away throws it. T again, with the torch ready, puts it out.
func torch_key() -> void:
	var torch := _carried_torch()
	if torch == "":
		_say("Can't: you carry no torch that will burn.")
		return
	var flame := (zone.entities[torch] as Entity).get_part("LightSource") as LightSource
	if flame.lit and mode == "torch":
		_do({"type": "light", "item": torch})
		mode = ""
		return
	if not flame.lit:
		_do({"type": "light", "item": torch})
	mode = "torch"


## The first carried torch that still has turns to burn, or "".
func _carried_torch() -> String:
	for item_id in (zone.hero().get_part("Inventory") as Inventory).items:
		var flame := (zone.entities[item_id] as Entity).get_part("LightSource") as LightSource
		if flame != null and flame.turns_left > 0:
			return item_id
	return ""


func _torch_words() -> String:
	var torch := _carried_torch()
	if torch == "":
		return "Torch: you carry none."
	var flame := (zone.entities[torch] as Entity).get_part("LightSource") as LightSource
	return "Torch (%s, %d turns left): click your tile or one beside you to set it alight (+%d heat), or further away to throw it. T again puts it out." % ["lit" if flame.lit else "out", flame.turns_left, Fire.TORCH_HEAT]


## Z: ready the storm glass, if you carry one.
func glass_key() -> void:
	if _carried_id("storm_glass") == "storm_glass":
		_say("Can't: you carry no storm glass.")
		return
	mode = "glass"


func _bolt_preview() -> Dictionary:
	if mode != "glass" or not zone.grid.in_bounds(hover):
		return {}
	return Lightning.preview(zone, zone.hero(), _carried_id("storm_glass"), hover)


## "The bolt would run through the water and hit you and Seal bull for 4." and the like.
func _bolt_words(bolt: Dictionary) -> String:
	if not bool(bolt["ok"]):
		return "Can't use the storm glass there: %s." % REASONS.get(str(bolt["reason"]), str(bolt["reason"]).replace("_", " "))
	var who := PackedStringArray()
	for eid: String in bolt["hits"]:
		who.append("you" if eid == zone.hero_id else _name(eid))
	var how := "would run through the water (%d tiles)" % (bolt["tiles"] as Array).size() if bool(bolt["conductive"]) else "would strike this tile"
	if who.is_empty():
		return "The bolt %s and hit no one." % how
	return "The bolt %s and hit %s for %d." % [how, " and ".join(who), int(bolt["damage"])]


## G: fill a container from a pool or the sea you click.
func fill_key() -> void:
	mode = "fill"


func _pour_words() -> String:
	var item: Entity = zone.entities.get(pour_item)
	var held := item.get_part("LiquidContainer") as LiquidContainer if item != null else null
	if held == null or held.drams <= 0 or not Liquids.KINDS.has(held.liquid):
		return "Pour: choose a container with P."
	return "Pour the %s (%s, %d drams): click your tile or one beside you. P again for the next container." % [zone.name_of(pour_item).to_lower(), str(Liquids.KINDS[held.liquid]["name"]), held.drams]


## The first carried container that can take the liquid on tile p.
func _fill_item(p: Vector2i) -> String:
	var liquid := Liquids.main(zone, p)
	for item_id in (zone.hero().get_part("Inventory") as Inventory).items:
		var held := (zone.entities[item_id] as Entity).get_part("LiquidContainer") as LiquidContainer
		if held != null and held.drams < held.capacity and (held.drams == 0 or held.liquid == liquid):
			return item_id
	return ""


## C: start or stop sneaking (free; each sneaking step takes twice as long).
func sneak_key() -> void:
	_do({"type": "sneak"})
	_say("You move quietly: steps take twice as long, and you are noticed 2 tiles closer." if Stealth.sneaking(zone.hero()) else "You walk normally again.")


func _name(eid: String) -> String:
	if eid == zone.hero_id:
		return "You"
	var tail := eid.get_slice("_", eid.get_slice_count("_") - 1)
	var suffix := tail if tail.is_valid_int() and eid.contains("_") else ""
	return ("%s %s" % [zone.name_of(eid), suffix]).strip_edges()


func _say(line: String) -> void:
	# The same line again folds into the last one with a count, so a new line stands out.
	if not log_lines.is_empty():
		var last := log_lines[log_lines.size() - 1]
		var times := 1
		var bare := last
		var at := last.rfind(" (x")
		if at > 0 and last.ends_with(")") and last.substr(at + 3, last.length() - at - 4).is_valid_int():
			times = int(last.substr(at + 3, last.length() - at - 4))
			bare = last.substr(0, at)
		if bare == line:
			log_lines[log_lines.size() - 1] = "%s (x%d)" % [line, times + 1]
			return
	log_lines.append(line)


## Keeps a tall panel (the build list) above the key bar once it has been laid out.
func _process(_delta: float) -> void:
	if _ui_panel != null and _ui_panel.visible:
		_ui_panel.position.y = clampf(630.0 - _ui_panel.size.y, 16.0, 250.0)
	if _ui_hover != null:
		var box := _ui_hover.get_parent() as Control
		box.reset_size()
		box.position.y = clampf(624.0 - box.size.y, 16.0, 120.0)


# --- input -------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = event.position
		hover = _tile_under(event.position)
		_refresh()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click(_tile_under(event.position))
	elif event is InputEventKey and event.pressed:
		if _ui_panel.visible and ((event.keycode >= KEY_1 and event.keycode <= KEY_9) or event.keycode == KEY_0):
			_pick(9 if event.keycode == KEY_0 else event.keycode - KEY_1)
			_refresh()
			return
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
				_aim(event.keycode - KEY_1)
			KEY_X:
				mode = "attack"
			KEY_W:
				_toggle_wield()
			KEY_M:
				map_open = not map_open
				talk_view = {}
			KEY_R:
				if mode == "build":
					build_turn = (build_turn + 1) % 4
				else:
					mode = "rock"
			KEY_N:
				mode = "noisemaker"
			KEY_A:
				if hero.archetype_id == "breaker":
					_do({"type": "hold"})
				else:
					mode = "archetype"
			KEY_S:
				_do({"type": "search"})
			KEY_C:
				sneak_key()
			KEY_P:
				pour_key()
			KEY_G:
				fill_key()
			KEY_T:
				torch_key()
			KEY_Z:
				glass_key()
			KEY_K:
				build_key()
			KEY_J:
				journal_key()
			KEY_V:
				class_key()
			KEY_I:
				pack_key()
			KEY_B:
				mode = "whistle" if _carried_id("bone_whistle") != "" else mode
			KEY_F:
				fire_key()
			KEY_L:
				reload_key()
			KEY_SPACE:
				if event.ctrl_pressed:
					sleep_key()
				elif event.shift_pressed:
					_wait_a_while()
				else:
					_do({"type": "wait"})
			KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_6, KEY_KP_7, KEY_KP_8, KEY_KP_9:
				_step_key(event.keycode)
			KEY_ESCAPE:
				mode = ""
				_confirm_strike = ""
				talk_view = {}
				map_open = false
				pack_open = false
				journal_open = false
				class_open = false
				build_open = false
				build_kind = ""
				build_turn = 0
				world.talking = {}
			KEY_F5:
				if zone.hero() == null or not zone.is_alive(zone.hero()):
					_say("Can't save: you have died. The last save is untouched; F9 loads it.")
				else:
					_say("Saved." if save_game(save_path) == OK else "Can't: the save failed; the old save is untouched.")
			KEY_F9:
				if not load_game(save_path):
					_say("Can't: there is no save to load, or it is damaged.")
		_refresh()


## Screen directions for the arrow keys and the number pad. The camera looks from the south-east
## corner, so up the screen is north-west on the grid.
const STEP_KEYS := {
	KEY_UP: Vector2i(-1, -1), KEY_KP_8: Vector2i(-1, -1),
	KEY_DOWN: Vector2i(1, 1), KEY_KP_2: Vector2i(1, 1),
	KEY_LEFT: Vector2i(-1, 1), KEY_KP_4: Vector2i(-1, 1),
	KEY_RIGHT: Vector2i(1, -1), KEY_KP_6: Vector2i(1, -1),
	KEY_KP_7: Vector2i(-1, 0), KEY_KP_9: Vector2i(0, -1),
	KEY_KP_1: Vector2i(0, 1), KEY_KP_3: Vector2i(1, 0),
}
const WAIT_A_WHILE := 60  # Shift+Space waits up to this many turns


## A step key does what clicking the tile that way does with no mode on: step, talk, row, travel.
func _step_key(code: int) -> void:
	# A conversation holds you, as in Qud: leave it (Esc or a choice) before you walk.
	if zone.hero() == null or not STEP_KEYS.has(code) or not talk_view.is_empty() or class_open:
		return
	mode = ""
	_click(zone.hero().pos + STEP_KEYS[code])


## Waits up to an hour, stopping as soon as anything happens: a hostile comes into sight, you are
## hurt, someone speaks or the zone changes.
func _wait_a_while() -> void:
	var h := zone.hero()
	var start := zone
	var waited := 0
	while waited < WAIT_A_WHILE:
		if _hostile_in_sight():
			if waited == 0:
				_say("Can't wait: something hostile is in sight.")
			break
		var hp := _hp_of(h)
		var lines := log_lines.size()
		_do({"type": "wait"})
		waited += 1
		if zone != start or log_lines.size() != lines or _hp_of(h) < hp:
			break
	if waited > 0:
		_say("You wait %d minute%s." % [waited, "" if waited == 1 else "s"])


func _hp_of(e: Entity) -> int:
	var anatomy := e.get_part("Anatomy") as Anatomy
	var total := 0
	if anatomy != null:
		for part: BodyPart in anatomy.body.parts.values():
			total += part.hp
	return total


func _hostile_in_sight() -> bool:
	var h := zone.hero()
	for eid in zone.actors():
		var e: Entity = zone.entities[eid]
		if e != h and Factions.hostile(zone, e, h) and TileGrid.distance(h.pos, e.pos) <= Zone.SIGHT_RADIUS and zone.grid.can_see(h.pos, e.pos) and makes_out(e):
			return true
	return false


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
		if zone.hero() != null and TileGrid.is_adjacent(p, zone.hero().pos):
			_do({"type": "step", "to": p})
		_refresh()
		return
	var creature := _creature_at(p)
	match mode:
		"rock", "noisemaker":
			_do({"type": "throw", "item": _carried_id(mode), "to": p})
		"fire":
			_do({"type": "fire", "to": p})
		"whistle":
			_do({"type": "blow", "item": _carried_id("bone_whistle"), "to": p})
		"pour":
			_do({"type": "pour", "item": pour_item, "to": p})
			mode = ""
		"glass":
			_do({"type": "discharge", "item": _carried_id("storm_glass"), "to": p})
			mode = ""
		"torch":
			var torch := _carried_torch()
			if p == zone.hero().pos or TileGrid.is_adjacent(p, zone.hero().pos):
				_do({"type": "apply", "item": torch, "to": p})
			else:
				_do({"type": "throw", "item": torch, "to": p})
			mode = ""
		"fill":
			_do({"type": "fill", "item": _fill_item(p), "from": p})
			mode = ""
		"class":
			var action := _class_action()
			if action == "burning_glass":
				_do({"type": action, "to": p})
			else:
				_do({"type": action, "target": creature.id if creature != null else ""})
			mode = ""
		"archetype":
			var verb: String = {"wildcaller": "mark", "artificer": "salvage"}.get(hero.archetype_id, "")
			var target := creature.id if creature != null else (zone.at(p)[0] if not zone.at(p).is_empty() else "")
			_do({"type": verb, "target": target})
		"build":
			_do({"type": "build", "building": build_kind, "to": p, "turn": build_turn})
			if mode == "":
				build_kind = ""
				build_turn = 0  # built; a refusal keeps build mode on so you can pick another tile
		"attack":
			if creature != null:
				_do({"type": "strike", "target": creature.id, "part": aim_part})
			elif Buildings.at(zone, p) != null:
				_do({"type": "take_down", "target": Buildings.at(zone, p).id})
			elif Walls.is_wall(zone, p):
				_do({"type": "smash", "to": p})
		_:
			var item := _loose_item_at(p)
			var near := p == zone.hero().pos or TileGrid.is_adjacent(p, zone.hero().pos)
			var thing := _thing_at(p)
			if creature != null and not Factions.hostile(zone, creature, zone.hero()) and TileGrid.is_adjacent(p, zone.hero().pos):
				if Talk.can_talk(zone, creature):
					_open_talk(creature.id)
				elif _confirm_strike != creature.id:
					_confirm_strike = creature.id
					_say("%s isn't hostile. Click them again to strike anyway; they will remember it." % _name(creature.id))
				else:
					_confirm_strike = ""
					_do({"type": "strike", "target": creature.id, "part": aim_part})
			elif thing != null and near and thing.has_part("Boat"):
				_do({"type": "row", "boat": thing.id})
			elif Buildings.piece_at(zone, p) != null and near and Buildings.piece_at(zone, p).has_part("ItemContainer"):
				pack_open = true
				pack_item = ""
			elif thing != null and p == zone.hero().pos and thing.has_part("Sanctuary"):
				_do({"type": "claim"})
			elif thing != null and near and (thing.has_part("Secret") or thing.has_part("HistoryMark")):
				_do({"type": "examine", "target": thing.id})
			elif creature != null:
				_confirm_strike = ""
				_do({"type": "strike", "target": creature.id, "part": aim_part})
			elif item != "" and (p == zone.hero().pos or TileGrid.is_adjacent(p, zone.hero().pos)):
				_do({"type": "pick_up", "item": item})
			else:
				_do({"type": "step", "to": p})
	_refresh()


func _do(action: Dictionary) -> void:
	var was := zone
	var before := zone.deeds.entries.size()
	var quests_before := hero.quests.duplicate(true)
	var xp_before := hero.xp
	var path_before := hero.journal.entries.size()
	var result := world.act(action)
	if not result["ok"]:
		_say("Can't: %s." % REASONS.get(str(result["reason"]), str(result["reason"]).replace("_", " ")))
		return
	mode = ""
	if str(action["type"]) == "pick_up":
		_say("You pick up %s." % _thing_words(zone, str(action["item"]), "the"))
	if str(action["type"]) == "wield":
		_say("You take up the %s." % zone.name_of(str(action["item"])).to_lower())
	_report(was, before)
	for i in range(path_before, hero.journal.entries.size()):
		var entry: Dictionary = hero.journal.entries[i]
		if str(entry.get("text", "")) != "" and hero.class_id == "":
			_say("Your path: %s" % str(entry["text"]))
	if not world.talking.is_empty() and Talk.still_open(world) != "":
		world.talking = {}
		talk_view = {}
	if str(action["type"]) == "row":
		_say("You row the currach across the Sound. It takes an hour and a half.")
	if hero.at_class_gate() and not class_shown:
		class_shown = true
		class_open = true
		_say("You have reached level %d. The System offers you a class: choose one (V)." % hero.level)
	if str(action["type"]) == "search" and zone.deeds.entries.slice(before).filter(func(d: Dictionary) -> bool: return str(d.get("type", "")) == "found").is_empty():
		_say("You search the ground around you and find nothing new.")
	if str(action["type"]) in ["claim", "build", "take_down"]:
		_rebuild()  # the heart's glow, or a building's walls and doorway, change the ground
	if str(action["type"]) == "smash" and zone.grid.terrain(action["to"]) == TileGrid.RUBBLE:
		_say("The wall gives way to rubble.")
		_rebuild()
	_after(quests_before, xp_before)


## After anything that can move you or change your quests: follow the hero into a new zone
## and say what changed in the journal.
func _after(quests_before: Dictionary, xp_before: int) -> void:
	if world.active != zone:
		zone = world.active
		_rebuild()
		_say("You come to %s." % Zones.MAP.get(zone.id, {}).get("name", zone.id))
	for quest_id: String in hero.quests:
		var def: QuestDef = db.quests.get(quest_id)
		if def == null:
			continue
		var had: Array = quests_before.get(quest_id, {}).get("steps_done", [])
		if not quests_before.has(quest_id):
			_say("New quest: %s." % def.name)
		for step: String in hero.quests[quest_id]["steps_done"]:
			if not had.has(step):
				_say("Journal: %s Done." % str(def.step_text.get(step, step)))
		if Quests.done(hero, quest_id) and not bool(quests_before.get(quest_id, {}).get("done", false)):
			_say("Quest finished: %s." % def.name)
	if hero.xp > xp_before:
		_say("+%d experience." % (hero.xp - xp_before))


## Says in plain words what the deeds recorded since `before` were.
func _report(was: Zone, before: int) -> void:
	# A death is recorded inside the blow that causes it; tell it after that blow.
	var order: Array = []
	var deaths: Array = []
	for i in range(before, was.deeds.entries.size()):
		if str(was.deeds.entries[i]["type"]) == "killed":
			deaths.append(i)
		else:
			order.append(i)
			order.append_array(deaths)
			deaths.clear()
	order.append_array(deaths)
	for i: int in order:
		var d: Dictionary = was.deeds.entries[i]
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
			"burned":
				if int(d["damage"]) > 0:
					_say("%s for %d." % ["You burn" if str(d["target"]) == zone.hero_id else "%s burns" % _name(str(d["target"])), int(d["damage"])])
			"killed":
				_say("%s %s." % [whom.capitalize() if whom == "you" else whom, "die" if whom == "you" else "falls"])
			"critical":
				_say("CRITICAL CONDITION. The next blow to a vital part kills you.")
			"marked":
				_say("You mark %s (1 damage). Your next hit on it does 2 more." % _name(str(d["target"])))
			"rooted":
				_say("Roots take %s: whatever it meant to do waits." % _name(str(d["target"])))
			"detonated":
				_say("Your Mark on %s bursts." % _name(str(d["target"])))
			"countered":
				_say("You hit %s back with all you have held (+%d)." % [_name(str(d["target"])), int(d.get("stored", 0))])
			"lamp_set":
				_say(("Your old lamp goes out. " if bool(d.get("replaced", false)) else "") + "You set a lamp beside you. It will burn for 60 turns.")
			"lured":
				_say("%s goes after the noise." % _name(str(d["target"])))
			"salvaged":
				_say("You strip something useful from %s." % _name(str(d["target"])))
			"thrown":
				var item := str(db.blueprints.defs[str(d["item"])].display_name).to_lower() if db.blueprints.defs.has(str(d["item"])) else str(d["item"])
				if str(d["item"]) == "lamp_oil_flask":
					_say("It breaks and spills lamp oil.")
				if str(d["hit"]) != "":
					_say("Your %s hits %s." % [item, _name(str(d["hit"]))])
				else:
					_say("Your %s lands." % item + (" It clatters." if item == "noisemaker" else ""))
			"set_alight":
				_say("You put the torch to it.")
			"discharged":
				var who := PackedStringArray()
				for eid: String in d["hits"]:
					who.append("you" if eid == zone.hero_id else _name(eid))
				_say("Lightning cracks from the storm glass%s." % (" and strikes " + " and ".join(who) if not who.is_empty() else ""))
			"wall_struck":
				_say("You strike the wall for %d." % int(d["damage"]))
			"filled":
				_say("You fill the %s with %s (%d drams)." % [zone.name_of(str(d["target"])).to_lower(), str(Liquids.KINDS.get(str(d["item"]), {}).get("name", str(d["item"]))), int(d["drams"])])
			"poured":
				_say("You pour out the %s." % str(Liquids.KINDS.get(str(d["item"]), {}).get("name", str(d["item"]))))
			"built":
				_say("You build %s." % _a((db.buildings[str(d["kind"])] as BuildingDef).display_name.to_lower()))
			"taken_down":
				var back: Dictionary = d.get("back", {})
				_say("You take the %s down: %s%s." % [(db.buildings[str(d["kind"])] as BuildingDef).display_name.to_lower(), (_needs_words(back) + " comes back") if not back.is_empty() else "nothing comes back", "; what it held is on the ground" if bool(d.get("spilled", false)) else ""])
				var homeless := PackedStringArray()
				for person: String in d.get("moved_out", []):
					homeless.append(_name(person))
				if not homeless.is_empty():
					_say("%s %s their bed%s and %s with you again." % [" and ".join(homeless), "loses" if homeless.size() == 1 else "lose", "" if homeless.size() == 1 else "s", "comes" if homeless.size() == 1 else "come"])
			"slept":
				var hours := int(d["turns"]) / 60
				var span := ("%d hour%s %d minutes" % [hours, "" if hours == 1 else "s", int(d["turns"]) % 60]) if hours > 0 else "%d minutes" % int(d["turns"])
				var woke: String = {"healed": "healed", "dawn": "at dawn", "hurt": "hurt", "hostile_in_sight": "to something hostile in sight", "long_enough": "after a long sleep"}.get(str(d["woke"]), "")
				var seen := str(d.get("by", ""))
				if seen != "" and zone.entities.has(seen):
					woke = "to see %s %s" % [_a(zone.name_of(seen)), _direction(zone.hero().pos, (zone.entities[seen] as Entity).pos)]
				_say("You sleep for %s and wake %s." % [span, woke])
			"moved_in":
				_say("%s moves into the shelter." % _name(str(d["target"])))
			"work_done":
				_say("%s makes a %s at the %s." % [_name(str(d["actor"])), str(db.blueprints.defs[str(d["makes"])].display_name).to_lower(), zone.name_of(str(d["target"])).to_lower()])
			"crafted":
				_say("You make a %s." % Crafting.recipe_name(db, str(d["recipe"])))
			"took_apart":
				_say("You take the %s apart." % str(db.blueprints.defs[str(d["item"])].display_name).to_lower())
			"modded":
				_say("Your %s is now %s." % [str(db.blueprints.defs[str(d["item"])].display_name).to_lower(), Crafting.recipe_name(db, str(d["mod"]))])
			"claimed":
				_say("You claim the heart. The System marks you as its guardian; the place is yours.")
			"found":
				_say("You find %s." % _thing_words(was, str(d["target"]), "a"))
			"hero_shot":
				var ammo: String = db.blueprints.defs[str(d["item"])].display_name.to_lower() if db.blueprints.defs.has(str(d["item"])) else str(d["item"])
				if str(d["target"]) == "":
					_say("Your %s lands." % ammo)
				elif int(d["pens"]) == 0:
					_say("Your %s glances off %s." % [ammo, _name(str(d["target"]))])
				else:
					_say("Your %s hits %s in the %s for %d." % [ammo, _name(str(d["target"])), str(d["part"]).replace("_", " "), int(d["damage"])])
			"crit":
				var why := "didn't see you coming" if str(d["why"]) == "unaware" else "was flanked"
				var rider := str(d.get("rider", ""))
				var tail := "; the blow %s" % Combat.RIDER_WORDS[rider] if Combat.RIDER_WORDS.has(rider) and rider != "pierce" else ""
				_say("Crit! %s %s%s." % [_name(str(d["target"])), why, tail])
			"severed":
				_say("%s's %s comes off." % [_name(str(d["target"])), str(Body.LIMB_WORDS.get(str(d["part"]), str(d["part"]).replace("_", " ")))])
			"secret_found":
				var thing: Entity = was.entities.get(str(d["target"]))
				var secret := thing.get_part("Secret") as Secret if thing != null else null
				_say("Secret: %s" % (secret.note if secret != null else ""))
			"carving_read", "relic_read":
				for sid: String in d.get("told", []):
					_say("The System gives you the words. %s" % str(hero.secrets.get(sid, {}).get("text", "")))
			"carving_again":
				_say("You read the stone again. %s You know this already." % str(d.get("text", "")))
			"carving_known":
				_say("The stone holds nothing you haven't read: the System has given you all it says of the %s." % str(d.get("people", "")))


## Saves the hero and the world (a folder: hero.json and world.json). Returns OK or the
## error; a failed write keeps the old save.
func save_game(path: String) -> Error:
	if world == null or zone.hero() == null or not zone.is_alive(zone.hero()):
		return ERR_UNAVAILABLE  # a dead survivor is not saved over the last good save
	return SaveStore.save_world(path, hero, streams, world)


## Loads the hero and the world and redraws. False if there is no usable save.
func load_game(path: String) -> bool:
	if not DirAccess.dir_exists_absolute(path) and FileAccess.file_exists(legacy_save_path):
		path = legacy_save_path
	var loaded := SaveStore.load_world(path, db)
	if not loaded["ok"]:
		return false
	hero = loaded["hero"]
	streams = loaded["rng"]
	world = loaded["world"]
	zone = world.active
	_rebuild()
	_say("Loaded.")
	_refresh()
	return true


# --- talk, trade and the map -------------------------------------------------------------

func _open_talk(npc_id: String) -> void:
	map_open = false
	var v := Talk.open(world, npc_id)
	if not v["ok"]:
		_say("Can't: %s." % REASONS.get(str(v["reason"]), str(v["reason"]).replace("_", " ")))
		talk_view = {}
		return
	talk_view = v
	_refresh()


## Picks the n-th line of the open panel (talk choices or map places).
func _pick(n: int) -> void:
	if class_open:
		var offers: Array = _class_lines()["lines"]
		if n < offers.size() and bool(offers[n]["enabled"]):
			var why := world.choose_class(str(offers[n]["class"]))
			if why != "":
				_say("Can't: %s." % REASONS.get(why, why.replace("_", " ")))
				return
			class_open = false
			var def: ClassDef = db.classes[hero.class_id]
			_say("The System accepts you: you are a %s. %s is yours on V. %s" % [def.display_name, CLASS_WORDS.get(def.actions[0], def.actions[0]), def.passive_text])
		return
	if journal_open:
		var pages: Array = _journal_lines()["lines"]
		if n < pages.size() and bool(pages[n]["enabled"]):
			journal_page += int(pages[n]["page"])
		return
	if build_open:
		var choices: Array = _build_lines()["lines"]
		if n < choices.size() and bool(choices[n]["enabled"]):
			build_kind = str(choices[n]["kind"])
			mode = "build"
			build_open = false
		return
	if pack_open:
		var lines: Array = _pack_lines()["lines"]
		if n >= lines.size() or not bool(lines[n]["enabled"]):
			return
		var line: Dictionary = lines[n]
		if line.has("open"):
			pack_item = str(line["open"])
		elif line.has("do"):
			_do(line["do"])
			pack_open = true
			if not (zone.hero().get_part("Inventory") as Inventory).items.has(pack_item):
				pack_item = ""
		else:
			pack_item = ""
		return
	if map_open:
		var options := world.travel_options()
		var shown := options.filter(func(o: Dictionary) -> bool: return str(o["reason"]) != "here" and str(o["reason"]) != "not_visited")
		if n < shown.size():
			_travel(str(shown[n]["zone"]))
		return
	if talk_view.is_empty():
		return
	var choices: Array = talk_view["choices"]
	if n < choices.size():
		_choose(str(choices[n]["id"]))


func _choose(choice_id: String) -> void:
	var quests_before := hero.quests.duplicate(true)
	var xp_before := hero.xp
	var before := zone.deeds.entries.size()
	var secrets_before := hero.secrets.keys()
	var v := Talk.choose(world, choice_id)
	for secret_id: String in hero.secrets:
		if not secrets_before.has(secret_id):
			_say("Secret: %s" % str(hero.secrets[secret_id]["text"]))
	if not v["ok"] and not bool(v.get("closed", false)):
		_say("Can't: %s." % REASONS.get(str(v["reason"]), str(v["reason"]).replace("_", " ")))
		return
	for i in range(before, zone.deeds.entries.size()):
		var d: Dictionary = zone.deeds.entries[i]
		match str(d["type"]):
			"bought":
				_say("You buy a %s for %d aetherium." % [db.blueprints.defs[str(d["item"])].display_name.to_lower(), int(d["price"])])
			"sold":
				_say("You sell a %s for %d aetherium." % [db.blueprints.defs[str(d["item"])].display_name.to_lower(), int(d["price"])])
			"gave":
				_say("You give %s a %s." % [_name(str(d["target"])), db.blueprints.defs[str(d["item"])].display_name.to_lower()])
			"recruited":
				_say("%s comes with you." % _name(str(d["target"])))
			"moved_in":
				_say("%s moves into the shelter." % _name(str(d["target"])))
			"moved_out":
				_say("%s moves out of the shelter and goes back to their own day." % _name(str(d["target"])))
	talk_view = {} if bool(v.get("closed", false)) else v
	if bool(v.get("closed", false)) and str(v["reason"]) != "":
		_say("The talk ends: %s." % REASONS.get(str(v["reason"]), str(v["reason"]).replace("_", " ")))
	_after(quests_before, xp_before)
	_refresh()


func _travel(zone_id: String) -> void:
	var quests_before := hero.quests.duplicate(true)
	var xp_before := hero.xp
	var result := world.travel(zone_id)
	if not result["ok"]:
		_say("Can't: %s." % REASONS.get(str(result["reason"]), str(result["reason"]).replace("_", " ")))
		return
	map_open = false
	_after(quests_before, xp_before)
	_refresh()


## Wields the best weapon you carry, or puts it away if you hold one.
static func _a(noun: String) -> String:
	return ("an " if "aeiou".contains(noun.left(1)) else "a ") + noun


func _wielding_text(h: Entity) -> String:
	var missile := zone.held_missile(h)
	if missile != null:
		return "Wielding: %s (%s)" % [missile.name, "loaded" if missile.loaded != "" else "empty: press L"]
	return "Wielding: %s" % str(Combat.weapon(h, zone)["name"])


## F: take up a carried sling or bow if you hold none; then aim it (click a tile to loose).
func fire_key() -> void:
	var h := zone.hero()
	if zone.held_missile(h) == null:
		var inv := h.get_part("Inventory") as Inventory
		for item_id in inv.items:
			if (zone.entities[item_id] as Entity).has_part("MissileWeapon"):
				_do({"type": "wield", "item": item_id})
				_say("Press L to load it, then F to aim.")
				_refresh()
				return
		_say("Can't: %s." % REASONS["no_missile_weapon"])
		return
	var w := zone.held_missile(h)
	if w.loaded == "":
		_say("Can't: %s." % REASONS["not_loaded"])
		return
	mode = "fire"
	_refresh()


## L: load the held sling or bow.
func reload_key() -> void:
	_do({"type": "reload"})
	_refresh()


func _toggle_wield() -> void:
	var inv := zone.hero().get_part("Inventory") as Inventory
	if inv.wielded != "":
		_do({"type": "unwield"})
		return
	var best := ""
	var best_damage := 0
	for item_id in inv.items:
		var w := (zone.entities[item_id] as Entity).get_part("MeleeWeapon") as MeleeWeapon
		if w != null and w.damage > best_damage:
			best = item_id
			best_damage = w.damage
	if best == "":
		_say("Can't: you carry nothing to fight with.")
		return
	_do({"type": "wield", "item": best})


## I: open or close the pack.
## K opens the build panel where you claimed a heart; outside one it says why not.
## Sleep where you stand, as in Qud: until healed, or until dawn when nothing needs healing.
func sleep_key() -> void:
	var was := zone
	var before := zone.deeds.entries.size()
	var quests_before := hero.quests.duplicate(true)
	var xp_before := hero.xp
	mode = ""
	var v := Rest.sleep(zone)
	if not bool(v["ok"]):
		_say("Can't sleep: %s." % {"hostile_in_sight": "something hostile is in sight", "on_fire": "you are burning; step into water to put it out", "rested": "you are rested, and it is still morning"}.get(str(v["reason"]), str(v["reason"]).replace("_", " ")))
		return
	_report(was, before)
	_after(quests_before, xp_before)


func build_key() -> void:
	if Buildings.heart_of(zone, zone.hero_id) == Zone.NO_LURE:
		_say("Can't build: %s." % REASONS["not_your_place"])
		return
	build_open = not build_open
	build_kind = ""
	pack_open = false
	map_open = false
	talk_view = {}


## The build panel: each kind of building, what it costs, what you have, what it unlocks.
func _build_lines() -> Dictionary:
	var h := zone.hero()
	var lines: Array = []
	var ids := PackedStringArray(db.buildings.keys())
	ids.sort()
	for kind in ids:
		var def: BuildingDef = db.buildings[kind]
		var short := Buildings.missing(zone, h, def.cost)
		var where: String = {"in_glow": " Must stand in the heart's glow.", "not_in_glow": " Must stand outside the heart's glow."}.get(def.placement, "")
		var text := "%s (%s): %s%s" % [def.display_name, _needs_words(def.cost), def.unlocks, where]
		if not short.is_empty():
			text += "  (you lack %s)" % _needs_words(short)
		lines.append({"text": text, "enabled": short.is_empty(), "kind": kind})
	return {"text": "Build: pick one, point to see where it stands, R to turn it, click to build from beside it. Pack and stockpiles pay; take apart driftwood and wrecks for more (I).", "lines": lines}


## In build mode, what building the chosen kind on `p` would do, in words.
func _build_words(p: Vector2i) -> String:
	var v := Buildings.preview(zone, zone.hero(), build_kind, p, build_turn)
	var def: BuildingDef = db.buildings.get(build_kind)
	if def == null:
		return ""
	var out := PackedStringArray(["%s here: costs %s. %s" % [def.display_name, _needs_words(def.cost), def.unlocks]])
	for rule: String in v["rules"]:
		out.append(rule)
	if bool(v["ok"]):
		out.append("Click to build it (%d turns). R turns it." % def.build_turns)
	else:
		var why := str(REASONS.get(str(v["reason"]), str(v["reason"]).replace("_", " ")))
		if str(v["reason"]) == "lacks_materials":
			why = "you lack %s" % _needs_words(v["missing"])
		out.append("Can't build here: %s." % why)
	return "\n".join(out)


## A building under the pointer: what it is, what it unlocks, who lives and works there.
func _building_words(e: Entity) -> String:
	var def := Buildings.def_of(zone, e)
	if def == null:
		return zone.name_of(e.id)
	var out := PackedStringArray(["%s. %s" % [def.display_name, def.unlocks]])
	for eid in zone.at(hover):
		var thing: Entity = zone.entities[eid]
		var desc := thing.get_part("Description") as Description
		if desc != null and (thing == e or (thing.get_part("BuildingPiece") as BuildingPiece) != null):
			out.append("Here: " + desc.text)
	if def.beds > 0:
		var b := e.get_part("Building") as Building
		var who := PackedStringArray()
		for r in b.residents:
			who.append(zone.name_of(r))
		out.append("Beds: %d of %d free%s." % [Hub.beds_free(zone, e), def.beds, (" (%s lives here)" % ", ".join(who)) if not who.is_empty() else ""])
	var work := Hub.work_words(zone, e)
	if work != "":
		out.append(work)
	var held := e.get_part("Inventory") as Inventory
	if held != null:
		var counts := {}
		for item_id in held.items:
			var item: Entity = zone.entities[item_id]
			var stack := item.get_part("Stack") as Stack
			counts[item.blueprint] = int(counts.get(item.blueprint, 0)) + (stack.count if stack != null else 1)
		out.append(("Holds: %s." % _needs_words(counts)) if not counts.is_empty() else "Holds nothing yet.")
	out.append("Strike any part of it (X) from beside it to take it down: half its materials come back.")
	return "\n".join(out)


func pack_key() -> void:
	build_open = false
	journal_open = false
	pack_open = not pack_open
	pack_item = ""
	map_open = false
	talk_view = {}


func journal_key() -> void:
	journal_open = not journal_open
	journal_page = 0
	pack_open = false
	build_open = false
	map_open = false
	talk_view = {}


const JOURNAL_PAGE := 5

## The journal (Caves of Qud's: histories and secrets you know, by date): fragments of the old
## world oldest first, then other secrets; five a page, Older and Newer to turn.
func _journal_lines() -> Dictionary:
	var entries := Lore.journal(world.history, hero)
	var pages := maxi(1, ceili(float(entries.size()) / JOURNAL_PAGE))
	journal_page = clampi(journal_page, 0, pages - 1)
	var shown := PackedStringArray()
	for i in range(journal_page * JOURNAL_PAGE, mini(entries.size(), (journal_page + 1) * JOURNAL_PAGE)):
		shown.append(str(entries[i]["text"]))
	var head := "Journal, page %d of %d. What you know of the old world that came with the System, oldest first, then other secrets. World seed %d." % [journal_page + 1, pages, world.history.seed_value if world.history != null else 0]
	if entries.is_empty():
		head += "\n\nNothing yet. Carved standing stones and people who know old stories can tell you."
	return {"text": head + ("\n\n" + "\n\n".join(shown) if not shown.is_empty() else ""), "lines": [
		{"text": "Older", "enabled": journal_page > 0, "page": -1},
		{"text": "Newer", "enabled": journal_page < pages - 1, "page": 1}]}


## The pack panel: each carried thing (pick one for what you can do with it), what you know how
## to make, and what lies in a chest beside you.
func _pack_lines() -> Dictionary:
	var h := zone.hero()
	var inv := h.get_part("Inventory") as Inventory
	if pack_item != "" and inv.items.has(pack_item):
		return _item_lines(pack_item)
	# A chest beside you comes first, so its things stay on screen however much you carry.
	var lines: Array = []
	for box_id in _boxes_beside():
		var box: Entity = zone.entities[box_id]
		var owner := (box.get_part("ItemContainer") as ItemContainer).owner
		for item_id in (box.get_part("Inventory") as Inventory).items:
			var warn := "  (%s owns it: if they see you take it, it is theft)" % zone.name_of(owner) if owner != "" and owner != zone.hero_id and zone.entities.has(owner) else ""
			lines.append({"text": "Take the %s from the %s%s" % [zone.name_of(item_id).to_lower(), zone.name_of(box_id).to_lower(), warn], "enabled": true, "do": {"type": "take", "container": box_id, "item": item_id}})
	# Heavy things lying beside you that come apart (driftwood, a broken fence).
	for eid in _salvage_beside():
		lines.append({"text": "Take apart the %s beside you (%s)" % [zone.name_of(eid).to_lower(), _needs_words(Crafting.yield_of(zone, zone.hero(), eid))], "enabled": true, "do": {"type": "take_apart", "item": eid}})
	# Loose things of one kind (twelve arrows) share a line; what is in hand or worn has its own.
	var counted := {}
	var first := {}
	for item_id in inv.items:
		var e: Entity = zone.entities[item_id]
		if inv.wielded == item_id or inv.slot_of(item_id) != "":
			continue
		var stack := e.get_part("Stack") as Stack
		var key := e.blueprint + "|" + zone.name_of(item_id) + "|" + ", ".join(_item_state(e))
		counted[key] = int(counted.get(key, 0)) + (stack.count if stack != null else 1)
		if not first.has(key):
			first[key] = item_id
	for item_id in inv.items:
		var e: Entity = zone.entities[item_id]
		var tags := _item_state(e)
		if inv.wielded == item_id:
			tags.append("in hand")
		if inv.slot_of(item_id) != "":
			tags.append("worn")
		var count := 1
		if inv.wielded != item_id and inv.slot_of(item_id) == "":
			var key := e.blueprint + "|" + zone.name_of(item_id) + "|" + ", ".join(_item_state(e))
			if first[key] != item_id:
				continue
			count = int(counted[key])
		else:
			var stack := e.get_part("Stack") as Stack
			count = stack.count if stack != null else 1
		var label := ("%d x " % count if count > 1 else "") + zone.name_of(item_id)
		lines.append({"text": label + (" (%s)" % ", ".join(tags) if not tags.is_empty() else ""), "enabled": true, "open": item_id})
	for recipe_id: String in db.recipes:
		var def: RecipeDef = db.recipes[recipe_id]
		if def.kind == "item" and Crafting.knows(hero, db, recipe_id):
			var ok := Crafting.has_all(zone, h, def.needs)
			lines.append({"text": "Make a %s (%s)%s" % [def.display_name, _needs_words(def.needs), "" if ok else "  (you lack the materials)"], "enabled": ok, "do": {"type": "craft", "recipe": recipe_id}})
	return {"text": "Your pack. Carrying %d of %d lb. Pick a thing to see what you can do with it." % [zone.carried_weight(h), zone.carry_capacity(h)], "lines": lines}


## What state a carried thing is in, as words for its pack line: a burnt-out or lit torch, what
## a flask holds.
func _item_state(e: Entity) -> PackedStringArray:
	var out := PackedStringArray()
	var flame := e.get_part("LightSource") as LightSource
	if flame != null:
		if flame.turns_left <= 0:
			out.append("burnt out")
		elif flame.lit:
			out.append("lit, %d turns left" % flame.turns_left)
	var held := e.get_part("LiquidContainer") as LiquidContainer
	if held != null:
		if held.drams <= 0:
			out.append("empty")
		else:
			out.append("%s, %d of %d drams" % [str(Liquids.KINDS.get(held.liquid, {}).get("name", held.liquid)), held.drams, held.capacity])
	return out


## What you can do with one carried thing.
func _item_lines(item_id: String) -> Dictionary:
	var h := zone.hero()
	var inv := h.get_part("Inventory") as Inventory
	var item: Entity = zone.entities[item_id]
	var lines: Array = []
	if (item.has_part("MeleeWeapon") or item.has_part("MissileWeapon")) and inv.wielded != item_id:
		lines.append({"text": "Take it in hand.", "enabled": true, "do": {"type": "wield", "item": item_id}})
	if item.has_part("Wearable"):
		if inv.slot_of(item_id) == "":
			lines.append({"text": "Wear it.", "enabled": true, "do": {"type": "wear", "item": item_id}})
		else:
			lines.append({"text": "Take it off.", "enabled": true, "do": {"type": "take_off", "item": item_id}})
	var flame := item.get_part("LightSource") as LightSource
	if flame != null and flame.turns_left > 0:
		lines.append({"text": "Put it out." if flame.lit else "Light it (%d turns left)." % flame.turns_left, "enabled": true, "do": {"type": "light", "item": item_id}})
	var parts_words := Crafting.yield_words(zone, item_id)
	if parts_words != "":
		lines.append({"text": "Take it apart. " + parts_words, "enabled": true, "do": {"type": "take_apart", "item": item_id}})
	for recipe_id: String in db.recipes:
		var def: RecipeDef = db.recipes[recipe_id]
		if def.kind != "mod" or not Crafting.fits(def, item):
			continue
		var why := Crafting.mod_refusal(zone, h, recipe_id, item_id)
		var gain := ", ".join(def.effect.keys().map(func(k: String) -> String: return "+%d %s" % [int(def.effect[k]), k.to_upper()]))
		lines.append({"text": "Mod it: %s (%s; %s)%s" % [def.display_name, gain, _needs_words(def.needs), "" if why == "" else "  (%s)" % REASONS.get(why, why.replace("_", " "))], "enabled": why == "", "do": {"type": "mod", "mod": recipe_id, "item": item_id}})
	for box_id in _boxes_beside():
		lines.append({"text": "Put it in the %s." % zone.name_of(box_id).to_lower(), "enabled": true, "do": {"type": "put", "container": box_id, "item": item_id}})
	lines.append({"text": "Drop it.", "enabled": true, "do": {"type": "drop", "item": item_id}})
	lines.append({"text": "Back to the pack.", "enabled": true})
	var desc := item.get_part("Description") as Description
	return {"text": "%s. %s" % [zone.name_of(item_id), desc.text if desc != null else ""], "lines": lines}


## "1 cloth, 1 timber".
func _needs_words(needs: Dictionary) -> String:
	var bits := PackedStringArray()
	for bp_id: String in needs:
		bits.append("%d %s" % [int(needs[bp_id]), str(db.blueprints.defs[bp_id].display_name).to_lower()])
	return ", ".join(bits)


## Chests on or beside the hero's tile.
## Things lying on or beside you that come apart and aren't someone else's chest, in id order.
func _salvage_beside() -> PackedStringArray:
	var h := zone.hero()
	var out := PackedStringArray()
	var ids := PackedStringArray(zone.entities.keys())
	ids.sort()
	for eid in ids:
		var e: Entity = zone.entities[eid]
		if e.pos == Zone.CARRIED or e.has_part("Building") or (e.pos != h.pos and not TileGrid.is_adjacent(h.pos, e.pos)):
			continue
		if zone.is_hidden(e) or Zone.is_light(e) or Crafting.yield_words(zone, eid) == "":
			continue
		var box := e.get_part("ItemContainer") as ItemContainer
		if box != null and box.owner != "" and box.owner != h.id:
			continue
		out.append(eid)
	return out


func _boxes_beside() -> PackedStringArray:
	var out := PackedStringArray()
	var h := zone.hero()
	for eid: String in zone.entities:
		var e: Entity = zone.entities[eid]
		if e.has_part("ItemContainer") and e.pos != Zone.CARRIED and Buildings.within_reach(zone, e, h.pos):
			out.append(eid)
	return out


## The talk or map panel's text and numbered choices.
func _panel_lines() -> Dictionary:
	if class_open:
		return _class_lines()
	if journal_open:
		return _journal_lines()
	if build_open:
		return _build_lines()
	if pack_open:
		return _pack_lines()
	if map_open:
		var lines: Array = []
		for o: Dictionary in world.travel_options():
			if str(o["reason"]) == "here" or str(o["reason"]) == "not_visited":
				continue
			if bool(o["ok"]):
				lines.append({"text": "%s: %d turns on foot (%s)." % [str(o["name"]), int(o["turns"]), str(o["why"])], "enabled": true})
			else:
				lines.append({"text": "%s: %s." % [str(o["name"]), REASONS.get(str(o["reason"]), str(o["reason"]))], "enabled": false})
		var known := PackedStringArray()
		for zid in hero.visited:
			known.append(str(Zones.MAP.get(zid, {}).get("name", zid)))
		return {"text": "The world map. You are at %s. Places you know: %s." % [Zones.MAP.get(zone.id, {}).get("name", zone.id), ", ".join(known)], "lines": lines}
	if talk_view.is_empty():
		return {}
	var out: Array = []
	for c: Dictionary in talk_view["choices"]:
		out.append({"text": str(c["text"]) + ("" if bool(c["enabled"]) else "  (%s)" % c["why"]), "enabled": bool(c["enabled"])})
	var said := str(talk_view["text"])
	var speaker := str(talk_view["speaker"])
	var narration := said.begins_with(speaker + " ") or said.begins_with("What will you") or said.begins_with("You ")
	return {"text": said if narration else "%s: \"%s\"" % [speaker, said], "lines": out}


func _refresh_panel() -> void:
	if _ui_panel == null:
		return
	var shown := _panel_lines()
	_ui_panel.visible = not shown.is_empty()
	for child in _ui_panel_buttons.get_children():
		_ui_panel_buttons.remove_child(child)
		child.queue_free()
	if shown.is_empty():
		return
	_ui_panel_text.text = str(shown["text"])
	_ui_panel.reset_size()  # shrink to the new text; _process lifts it above the key bar
	var i := 0
	for line: Dictionary in shown["lines"]:
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, line["text"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not bool(line["enabled"])
		b.autowrap_mode = TextServer.AUTOWRAP_WORD
		b.custom_minimum_size = Vector2(520, 0)
		b.add_theme_font_size_override("font_size", 14)
		var n := i
		b.pressed.connect(func() -> void:
			_pick(n)
			_refresh())
		_ui_panel_buttons.add_child(b)
		i += 1


## What lies past the edge at `outside` (a tile just off one side of the grid), or "".
func _edge_leads_to(outside: Vector2i) -> String:
	var off_x := outside.x == -1 or outside.x == zone.grid.width
	var off_y := outside.y == -1 or outside.y == zone.grid.height
	var in_x := outside.x >= 0 and outside.x < zone.grid.width
	var in_y := outside.y >= 0 and outside.y < zone.grid.height
	if not ((off_x and in_y) or (off_y and in_x)):
		return ""
	var next := str((Zones.EDGES.get(zone.id, {}) as Dictionary).get(world.edge_of(outside), ""))
	return str(Zones.MAP.get(next, {}).get("name", next)) if next != "" else ""


## The first thing on a tile that is not a creature: a boat, a heart, a carved stone.
func _thing_at(p: Vector2i) -> Entity:
	for eid in zone.at(p):
		var e: Entity = zone.entities[eid]
		if not e.has_part("Anatomy") and (e.has_part("Boat") or e.has_part("Sanctuary") or e.has_part("Secret") or e.has_part("HistoryMark")):
			return e
	return null


## Dev only: "step:3,2;strike:system_ram;wait:30;throw:noisemaker:4,5;mark:seal_bull;hold;
## part:leg_l;hover:6,11;hover_on:cathal;place:system_ram:9,11;give:storm_glass;key:torch;click:5,6;click_on:seal_bull;
## mode:attack;key:build;key:turn;key:sleep;key:journal;pick:3;remove:stone_warden;wound:torso:3" (place, give, remove
## and wound are staging for captures only).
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
			"search":
				_do({"type": "search"})
			"wield":
				_do({"type": "wield", "item": bits[1]})
			"fire_at":
				_do({"type": "fire", "to": (zone.entities[bits[1]] as Entity).pos})
			"fire_key":
				fire_key()
			"reload":
				reload_key()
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
			"talk":
				_open_talk(bits[1])
			"choose":
				_choose(":".join(bits.slice(1)))
			"travel":
				_travel(bits[1])
			"map":
				map_open = true
			"row":
				for eid: String in zone.entities:
					if (zone.entities[eid] as Entity).has_part("Boat"):
						_do({"type": "row", "boat": eid})
						break
			"examine", "wield":
				_do({"type": bits[0], "target": bits[1], "item": bits[1]})
			"give":
				var item := db.blueprints.spawn(bits[1], "dev_%s_%d" % [bits[1], zone.entities.size()])
				zone.give(zone.hero(), item)
			"key":
				match bits[1]:
					"torch": torch_key()
					"glass": glass_key()
					"pack": pack_key()
					"journal": journal_key()
					"sneak": sneak_key()
					"pour": pour_key()
					"build": build_key()
					"turn": build_turn = (build_turn + 1) % 4
					"sleep": sleep_key()
					"class": class_key()
			"xp":  # staging for captures and play-throughs: experience as if earned
				hero.gain_xp(int(bits[1]), db)
			"wound":  # staging for captures: set one of the hero's parts to this many points
				(zone.hero().get_part("Anatomy") as Anatomy).body.part(bits[1]).hp = int(bits[2])
			"pick":
				_pick(int(bits[1]) - 1)
			"remove":
				zone.entities.erase(bits[1])
				zone.plan_all()
			"click":
				var xy := bits[1].split(",")
				_click(Vector2i(int(xy[0]), int(xy[1])))
			"click_on":
				_click((zone.entities[bits[1]] as Entity).pos)
			"mode":
				mode = bits[1]
			"take_up":
				_do({"type": "wield", "item": _carried_id(bits[1])})
			_:
				_do({"type": bits[0]})
