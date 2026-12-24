extends GdUnitTestSuite
## The isometric screen explains itself (pillar 5) and drives the zone's rules without
## changing them. A new game starts at Ballycastle harbour; these tests start in Church Bay at
## 08:00, where the Q3 cast lives.

const SCENE := "res://scenes/iso_zone.tscn"


func _view(zone_id := "church_bay", minute := 480) -> Node:
	var view: Node = auto_free(load(SCENE).instantiate())
	add_child(view)
	view.start(zone_id, minute)
	return view


func _beside(view: Node, npc_id: String, offset := Vector2i(-1, 0)) -> Entity:
	var zone: Zone = view.zone
	var npc: Entity = zone.entities[npc_id]
	zone.hero().pos = npc.pos + offset
	zone.plan_all()
	return npc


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
	for path in ["res://rules/world/zone.gd", "res://rules/world/world.gd", "res://rules/world/talk.gd", "res://rules/world/trade.gd", "res://rules/world/parts/system_powers.gd", "res://rules/world/parts/anatomy.gd", "res://rules/world/equipment.gd"]:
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
	# The ram is grazing, not hunting you: your blow would be an unaware crit (Q5).
	assert_str(text).contains("Crit: they are unaware of you")
	view.aim_part = "head"
	assert_str(view._hover_text()).contains("against head AV")


func test_hover_names_an_islanders_activity() -> void:
	var view := _view()
	var zone: Zone = view.zone
	view.hover = (zone.entities["cathal"] as Entity).pos
	var text: String = view._hover_text()
	assert_str(text).contains("Cathal")
	assert_str(text).contains("Islander: wary")
	assert_str(text).contains("mending nets")
	assert_str(view._status_text()).starts_with("08:00")


func test_clicking_someone_friendly_talks_and_x_strikes() -> void:
	var view := _view()
	var zone: Zone = view.zone
	var cathal: Entity = zone.entities["cathal"]
	cathal.pos = zone.hero().pos + Vector2i(1, -1)
	zone.plan_all()
	view._click(cathal.pos)
	assert_int(zone.deeds.of_type("hero_struck").size()).is_equal(0)
	assert_bool(view.talk_view.is_empty()).is_false()
	assert_str(str(view.talk_view["speaker"])).is_equal("Cathal")
	view.talk_view = {}
	view.mode = "attack"
	view._click(cathal.pos)
	assert_int(zone.deeds.of_type("hero_struck").size()).is_equal(1)


func test_talk_panel_lists_numbered_choices() -> void:
	var view := _view()
	_beside(view, "siobhan")
	view._click((view.zone.entities["siobhan"] as Entity).pos)
	view._refresh()
	assert_bool(view._ui_panel.visible).is_true()
	var buttons: Array = view._ui_panel_buttons.get_children()
	assert_int(buttons.size()).is_greater(2)
	assert_str((buttons[0] as Button).text).starts_with("1. ")
	assert_str(view._ui_panel_text.text).contains("Siobhán")
	var trade := -1
	for i in buttons.size():
		if (buttons[i] as Button).text.contains("trade"):
			trade = i
	assert_int(trade).is_greater_equal(0)
	view._pick(trade)
	view._refresh()
	assert_str(view._ui_panel_text.text).contains("aetherium")
	var texts := PackedStringArray()
	for b in view._ui_panel_buttons.get_children():
		texts.append((b as Button).text)
	assert_str(" ".join(texts)).contains("Buy Spear for")


func test_clicking_beyond_an_edge_crosses() -> void:
	var view := _view()
	var zone: Zone = view.zone
	zone.hero().pos = Vector2i(0, 1)
	zone.plan_all()
	view.hover = Vector2i(-1, -1)  # nowhere (the start value) and corners lead nowhere
	assert_str(view._hover_text()).starts_with("Point at")
	view.hover = Vector2i(-4, 1)  # far off the map
	assert_str(view._hover_text()).starts_with("Point at")
	view.hover = Vector2i(-1, 1)
	assert_str(view._hover_text()).contains("Brockley")
	view._click(Vector2i(-1, 1))
	assert_str((view.zone as Zone).id).is_equal("brockley")
	assert_str("\n".join(view.log_lines)).contains("You come to Brockley.")


func test_map_panel_lists_known_places_with_turns() -> void:
	var view := _view()
	(view.hero as Hero).visited.append("east_light")
	view.map_open = true
	view._refresh()
	assert_bool(view._ui_panel.visible).is_true()
	assert_str(view._ui_panel_text.text).contains("Church Bay")
	var button := view._ui_panel_buttons.get_child(0) as Button
	assert_str(button.text).contains("the East Lighthouse: 60 turns on foot (cliff 60 at the East Lighthouse).")
	view._pick(0)
	assert_str((view.zone as Zone).id).is_equal("east_light")


func test_hover_lists_feeling_reasons() -> void:
	var view := _view()
	var cathal := _beside(view, "cathal")
	view.mode = "attack"
	view._click(cathal.pos)
	view.hover = cathal.pos
	var text: String = view._hover_text()
	assert_str(text).contains("feeling")
	assert_str(text).contains("hurt")


func test_a_throw_shows_where_it_lands_and_says_what_happened() -> void:
	var view := _view()
	var zone: Zone = view.zone
	TestKit.hand(zone, ["rock"])
	view.mode = "rock"
	view.hover = zone.hero().pos + Vector2i(2, -2)
	assert_str(view._hover_text()).contains("Your rock lands here")
	view._click(view.hover)
	assert_str(view.log_lines[-1]).contains("rock")


func test_the_game_saves_and_loads_from_the_screen() -> void:
	var view := _view()
	var path := "user://test_view_save"
	view._do({"type": "wait"})
	var before := JSON.stringify((view.world as World).to_dict())
	assert_int(view.save_game(path)).is_equal(OK)
	view._do({"type": "wait"})
	assert_bool(view.load_game(path)).is_true()
	assert_str(JSON.stringify((view.world as World).to_dict())).is_equal(before)
	for f in ["hero.json", "world.json"]:
		DirAccess.remove_absolute(path + "/" + f)
	DirAccess.remove_absolute(path)


## Review fix I3: a Q3 save (one file at user://game.json) still loads from the screen.
func test_the_screen_loads_a_q3_save() -> void:
	var view := _view()
	var folder := "user://test_no_save_here"
	view.save_path = folder
	var legacy := "user://game.json"
	assert_int(SaveStore.save_game(legacy, view.hero, view.streams, view.zone)).is_equal(OK)
	view.legacy_save_path = legacy
	assert_bool(view.load_game(folder)).is_true()
	assert_str((view.zone as Zone).id).is_equal("church_bay")
	DirAccess.remove_absolute(legacy)


## Q5 Task 10: F readies a missile weapon (and then aims it), L loads it, and hover in fire
## mode says what the shot would hit before you take it.
func test_fire_and_reload_from_the_screen() -> void:
	var view := _view()
	var zone: Zone = view.zone
	var h := zone.hero()
	# A Breaker starts with a cudgel; F takes up a carried sling instead (handed over here).
	TestKit.hand(zone, ["sling", "sling_stone", "sling_stone"])
	var ram: Entity = zone.entities["system_ram"]
	h.pos = zone.place_near(h, ram.pos + Vector2i(-4, 0))
	zone.plan_all()
	view.fire_key()
	assert_str((zone.entities[(h.get_part("Inventory") as Inventory).wielded] as Entity).blueprint).is_equal("sling")
	assert_str(view.mode).is_equal("")
	view.fire_key()  # not loaded yet
	assert_str("\n".join(view.log_lines)).contains("Can't: it isn't loaded")
	view.reload_key()
	assert_str((zone.entities[(zone.held_missile(h) as MissileWeapon).loaded] as Entity).blueprint).is_equal("sling_stone")
	view.fire_key()
	assert_str(view.mode).is_equal("fire")
	view.hover = ram.pos
	assert_str(view._hover_text()).contains("Your sling stone would hit")
	view._click(ram.pos)
	assert_str(view.mode).is_equal("")
	assert_str((zone.held_missile(h) as MissileWeapon).loaded).is_equal("")


## Q5: the log says in words what the new rules did: finds, shots, crits, severing, secrets.
func test_log_reports_q5_deeds() -> void:
	var view := _view()
	var zone: Zone = view.zone
	zone.hero().pos = Vector2i(29, 14)
	zone.plan_all()
	view._do({"type": "search"})
	assert_str("\n".join(view.log_lines)).contains("You find a hatchet.")
	_beside(view, "siobhan")
	view._open_talk("siobhan")
	view._choose("base_rite")
	view._choose("rite_buy_secret")
	assert_str("\n".join(view.log_lines)).contains("Secret: Siobhán keeps a cache of tools")
	var ram: Entity = zone.entities["system_ram"]
	zone.deeds.record("crit", zone.turn(), {"actor": zone.hero_id, "target": "system_ram", "why": "unaware", "rider": "cleave", "part": "leg_fl", "credit": "player"})
	zone.deeds.record("severed", zone.turn(), {"actor": zone.hero_id, "target": "system_ram", "part": "leg_fl", "credit": "player"})
	zone.deeds.record("hero_shot", zone.turn(), {"actor": zone.hero_id, "target": "system_ram", "at": str(ram.pos), "item": "sling_stone", "part": "torso", "pens": 1, "damage": 2, "credit": "player", "intent": "deliberate"})
	view._report(zone, zone.deeds.entries.size() - 3)
	var log := "\n".join(view.log_lines)
	assert_str(log).contains("Crit! System ram didn't see you coming; the blow cleaves armour.")
	assert_str(log).contains("System ram's front left leg comes off.")
	assert_str(log).contains("Your sling stone hits System ram in the torso for 2.")


## Review fix I2: hover names a creature's effects and the limbs it has lost.
func test_hover_shows_effects_and_lost_limbs() -> void:
	var view := _view()
	var zone: Zone = view.zone
	var ram: Entity = zone.entities["system_ram"]
	Effects.of(ram).add({"kind": "bleeding", "part": "torso", "turns": 3, "by": zone.hero_id})
	Effects.of(ram).add({"kind": "dazed"})
	(ram.get_part("Anatomy") as Anatomy).body.sever("leg_fl")
	view.hover = ram.pos
	var text: String = view._hover_text()
	assert_str(text).contains("Bleeding from the torso (3 turns).")
	assert_str(text).contains("Dazed: the next action takes twice as long.")
	assert_str(text).contains("Lost: front left leg")


## Review fix I3: a shot out of range or without a clear line says so in a shot's words.
func test_shot_refusals_have_their_own_words() -> void:
	var view := _view()
	assert_str(str(view.REASONS["out_of_missile_range"])).contains("range")
	assert_str(str(view.REASONS["no_clear_shot"])).contains("shot")


## Q6 Task 4: C toggles sneaking; hover says how close a creature must be to notice you, and
## whether it has; the status line shows the stance.
func test_sneaking_from_the_screen() -> void:
	var view := _view("east_light", 12 * 60)
	var zone: Zone = view.zone
	var bull: Entity = zone.entities["seal_bull"]
	zone.hero().pos = zone.place_near(zone.hero(), bull.pos + Vector2i(-4, 0))
	(bull.get_part("Brain") as Brain).clear_goals()  # forget wherever the hero first stood
	zone.plan_all()
	view.hover = bull.pos
	assert_str(view._hover_text()).contains("Notices you within 2 tiles (1 while you sneak).")
	assert_str(view._hover_text()).contains("It hasn't noticed you.")
	view.sneak_key()
	assert_bool(Stealth.sneaking(zone.hero())).is_true()
	assert_str(view._status_text()).contains("Sneaking")
	assert_str(view._hover_text()).contains("Notices you within 1 tile (sneaking).")
	view.sneak_key()
	assert_bool(Stealth.sneaking(zone.hero())).is_false()


## Q6 Task 4: at night you can't make out a creature past the dark's cap unless it stands in light.
func test_night_hides_creatures_you_cannot_make_out() -> void:
	var view := _view("east_light", 23 * 60)
	var zone: Zone = view.zone
	var bull: Entity = zone.entities["seal_bull"]
	zone.hero().pos = zone.place_near(zone.hero(), bull.pos + Vector2i(-4, 0))
	zone.plan_all()
	assert_bool(view.makes_out(bull)).is_false()
	view.hover = bull.pos
	assert_str(view._hover_text()).not_contains("Seal bull")
	zone.hero().pos = zone.place_near(zone.hero(), bull.pos + Vector2i(-2, 0))
	assert_bool(view.makes_out(bull)).is_true()


## Q6 Task 5: pointing past an edge warns you who will come with you.
func test_edge_hover_warns_who_will_follow() -> void:
	var view := _view("church_bay", 6 * 60)
	var zone: Zone = view.zone
	zone.hero().pos = Vector2i(0, 1)
	var hound := zone.db.blueprints.spawn("rail_hound", "chaser")
	zone.add(hound, Vector2i(1, 1))
	zone.plan_all()
	view.hover = Vector2i(-1, 1)
	assert_str(view._hover_text()).contains("Rail hound is next to you and will follow.")


## Q6 Task 6: pools show on hover with what they will do; P then a click pours, G then a click fills.
func test_torch_from_the_screen() -> void:
	var view := _view("church_bay", 12 * 60)
	var zone: Zone = view.zone
	var h := zone.hero()
	h.pos = Vector2i(10, 6)
	zone.plan_all()
	Liquids.pour(zone, Vector2i(11, 6), "lamp_oil", 32)
	view.torch_key()  # T lights the torch and readies it
	assert_str(view.mode).is_equal("torch")
	assert_str(view._actions_text()).contains("Torch (lit")
	view._click(Vector2i(11, 6))
	assert_bool(Fire.burning(zone, Vector2i(11, 6))).is_true()
	view.hover = Vector2i(11, 6)
	assert_str(view._hover_text()).contains("burning")
	Fire.temperature(h).temperature = 600
	view.hover = h.pos
	assert_str(view._hover_text()).contains("Burning: 2 a turn. Step into water to put it out.")


func test_storm_glass_from_the_screen() -> void:
	var view := _view("church_bay", 12 * 60)
	var zone: Zone = view.zone
	var h := zone.hero()
	h.pos = Vector2i(10, 6)
	zone.plan_all()
	var glass := TestKit.hand(zone, ["storm_glass"])[0]
	for x in range(10, 13):
		Liquids.pour(zone, Vector2i(x, 6), "water", 20)
	view.glass_key()
	assert_str(view.mode).is_equal("glass")
	view.hover = Vector2i(12, 6)
	assert_str(view._hover_text()).contains("The bolt would run through the water (3 tiles) and hit you")
	view._click(Vector2i(12, 6))
	assert_int((zone.entities[glass].get_part("StormGlass") as StormGlass).charges).is_equal(0)
	view.glass_key()
	view.hover = Vector2i(12, 6)
	assert_str(view._hover_text()).contains("the storm glass is spent; it fills again at dawn")


func test_break_a_wall_from_the_screen() -> void:
	var view := _view("church_bay", 12 * 60)
	var zone: Zone = view.zone
	var h := zone.hero()
	var wall := Vector2i(-1, -1)
	for y in zone.grid.height:
		for x in zone.grid.width:
			var p := Vector2i(x, y)
			if wall.x < 0 and zone.grid.terrain(p) == TileGrid.LOW_WALL:
				for d in TileGrid.NEIGHBOURS:
					if wall.x < 0 and zone.grid.terrain(p + d) == TileGrid.FLOOR and zone.blocker(p + d) == "":
						wall = p
						h.pos = p + d
	assert_int(wall.x).is_greater_equal(0)
	zone.plan_all()
	_ok_act(zone, {"type": "wield", "item": TestKit.hand(zone, ["hatchet"])[0]})
	view.hover = wall
	assert_str(view._hover_text()).contains("Your hatchet: PV 4 against AV 2, 3 a blow; the wall has 8 of 8 left (3 blows). Strike it (X) to break it.")
	view.mode = "attack"
	view._click(wall)
	assert_int(Walls.hp(zone, wall)).is_equal(5)


func _ok_act(zone: Zone, action: Dictionary) -> void:
	assert_bool(zone.act(action)["ok"]).is_true()


func test_pack_panel_wears_crafts_and_takes_apart() -> void:
	var view := _view("church_bay", 12 * 60)
	var zone: Zone = view.zone
	var h := zone.hero()
	view.pack_key()
	var shown: Dictionary = view._panel_lines()
	assert_str(str(shown["text"])).contains("Carrying")
	assert_str(view._status_text()).contains("Carrying")
	assert_str(view._status_text()).not_contains("Rocks")
	# Open the hatchet: take it apart from the panel.
	var hatchet := TestKit.hand(zone, ["hatchet"])[0]
	var lines: Array = view._panel_lines()["lines"]
	var at := lines.map(func(l: Dictionary) -> String: return str(l.get("open", ""))).find(hatchet)
	view._pick(at)
	var item_lines: Array = view._panel_lines()["lines"]
	var apart := item_lines.map(func(l: Dictionary) -> String: return str(l["text"])).filter(func(t: String) -> bool: return t.begins_with("Take it apart."))
	assert_str(str(apart[0])).is_equal("Take it apart. Takes apart into 1 scrap iron and 1 timber.")
	view._pick(item_lines.map(func(l: Dictionary) -> String: return str(l["text"])).find(apart[0]))
	assert_bool(zone.entities.has(hatchet)).is_false()
	assert_bool(view.pack_open).is_true()
	# Wear a jacket from the panel.
	var jacket := TestKit.hand(zone, ["oilskin_cloak"])[0]  # the back slot is free
	lines = view._panel_lines()["lines"]
	view._pick(lines.map(func(l: Dictionary) -> String: return str(l.get("open", ""))).find(jacket))
	item_lines = view._panel_lines()["lines"]
	view._pick(item_lines.map(func(l: Dictionary) -> String: return str(l["text"])).find("Wear it."))
	assert_str((h.get_part("Inventory") as Inventory).slot_of(jacket)).is_not_empty()
	# Craft a torch once the recipe is known.
	view.hero.recipes.append("torch")
	TestKit.hand(zone, ["cloth", "timber"])
	view.pack_item = ""
	lines = view._panel_lines()["lines"]
	var make := lines.map(func(l: Dictionary) -> String: return str(l["text"])).find("Make a torch (1 cloth, 1 timber)")
	assert_int(make).is_greater_equal(0)
	view._pick(make)
	assert_int(Crafting.count(zone, h, "torch")).is_equal(2)  # the kit's torch and the new one


func test_pour_and_fill_from_the_screen() -> void:
	var view := _view("church_bay", 12 * 60)
	var zone: Zone = view.zone
	var h := zone.hero()
	h.pos = Vector2i(10, 6)
	zone.plan_all()
	var flask := TestKit.hand(zone, ["lamp_oil_flask"])[0]
	view.pour_key()
	assert_str(view.mode).is_equal("pour")
	assert_str(view.pour_item).is_not_equal(flask)  # the waterskin comes first in the pack
	view.pour_key()  # P again: the next container
	assert_str(view.pour_item).is_equal(flask)
	assert_str(view._actions_text()).contains("Pour the flask of lamp oil (lamp oil, 32 drams)")
	view._click(Vector2i(11, 6))
	assert_int(Liquids.drams(zone, Vector2i(11, 6))).is_greater(0)
	view.hover = Vector2i(11, 6)
	assert_str(view._hover_text()).contains("Lamp oil (32 drams): it will burn.")
	assert_int((zone.entities[flask].get_part("LiquidContainer") as LiquidContainer).drams).is_equal(0)
	view.fill_key()
	assert_str(view.mode).is_equal("fill")
	view._click(Vector2i(11, 6))
	assert_str((zone.entities[flask].get_part("LiquidContainer") as LiquidContainer).liquid).is_equal("lamp_oil")


## The pack panel lists a chest beside you before your pack, and stacks arrows on one line.
func test_pack_panel_fits_a_wildcaller_beside_a_chest() -> void:
	var view := _view("church_bay", 12 * 60)
	var zone: Zone = view.zone
	TestKit.hand(zone, ["arrow", "arrow", "arrow", "arrow", "arrow", "arrow", "arrow", "arrow", "arrow", "arrow", "arrow", "arrow"])
	var chest: Entity = zone.entities["boathouse_chest"]
	zone.hero().pos = zone.place_near(zone.hero(), chest.pos)
	zone.plan_all()
	view.pack_key()
	var texts: Array = (view._panel_lines()["lines"] as Array).map(func(l: Dictionary) -> String: return str(l["text"]))
	assert_str(str(texts[0])).starts_with("Take the ")
	assert_int(texts.filter(func(t: String) -> bool: return t.contains("Arrow")).size()).is_equal(1)
	assert_bool(texts.any(func(t: String) -> bool: return t.begins_with("12 x Arrow"))).is_true()
