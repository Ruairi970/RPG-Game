extends GdUnitTestSuite
## Fixes for what the Q7 play-through (an agent playing the real window, 2026-12-23) found on
## screen: a stockpile's hover didn't say what it held, taking a building down didn't say what
## came back, moving in wasn't told, nothing said where materials come from, and salvage hover
## repeated itself.

const VIEW := "res://scenes/iso_zone.tscn"


func _hub() -> Node:
	var view: Node = auto_free(load(VIEW).instantiate())
	add_child(view)
	view.start("brockley", 12 * 60)
	var zone: Zone = view.zone
	for eid: String in zone.entities.keys():
		var e: Entity = zone.entities[eid]
		if e.blueprint == "stone_warden":
			zone.entities.erase(eid)
		elif e.has_part("Sanctuary"):
			(e.get_part("Sanctuary") as Sanctuary).claimed_by = zone.hero_id
			zone.hero().pos = e.pos + Vector2i(0, 2)
	zone.plan_all()
	return view


func _build(view: Node, kind: String, at: Vector2i) -> Entity:
	var zone: Zone = view.zone
	TestKit.hand(zone, [] if kind == "" else _cost(zone, kind))
	assert_str(Buildings.build(zone, zone.hero(), kind, at)).is_equal("")
	return Buildings.at(zone, at)


func _cost(zone: Zone, kind: String) -> Array:
	var out: Array = []
	var def: BuildingDef = zone.db.buildings[kind]
	for bp: String in def.cost:
		for i in int(def.cost[bp]):
			out.append(bp)
	return out


func test_a_stockpile_hover_says_what_it_holds() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	var pile := _build(view, "stockpile", zone.hero().pos + Vector2i(1, 0))
	view.hover = pile.pos
	assert_str(view._hover_text()).contains("Holds nothing yet.")
	zone.give(pile, zone.db.blueprints.spawn("cloth", "test_cloth"))
	assert_str(view._hover_text()).contains("Holds: 1 cloth.")


func test_taking_down_says_what_came_back() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	var pile := _build(view, "stockpile", zone.hero().pos + Vector2i(1, 0))
	zone.give(pile, zone.db.blueprints.spawn("cloth", "test_cloth"))
	view.mode = "attack"
	view._click(pile.pos)
	var said := "\n".join(view.log_lines)
	assert_str(said).contains("You take the stockpile down: 1 timber comes back")
	assert_str(said).contains("what it held is on the ground")


func test_moving_in_is_told() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	_build(view, "shelter", zone.hero().pos + Vector2i(1, 0))
	var cathal: Entity = Zones.build_zone("church_bay", zone.db).entities["cathal"]
	zone.add(cathal, zone.place_near(cathal, zone.hero().pos + Vector2i(-1, 0)))
	(cathal.get_part("Brain") as Brain).push_goal({"kind": "follow", "leader": zone.hero_id})
	zone.plan_all()
	view._open_talk("cathal")
	view._choose("hub_live")
	assert_str("\n".join(view.log_lines)).contains("Cathal moves into the shelter.")


func test_the_build_panel_says_where_materials_come_from() -> void:
	var view := _hub()
	view.build_key()
	assert_str(str(view._panel_lines()["text"])).contains("driftwood")


func test_salvage_hover_says_how_to_take_it_apart_once() -> void:
	var view := _hub()
	var zone: Zone = view.zone
	view.hover = zone.entities["brockley_fence"].pos
	assert_int(view._hover_text().count("take it apart")).is_equal(1)
