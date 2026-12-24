class_name Buildings
extends RefCounted
## Building at a hub: Cataclysm's construction on a Loop Hero camp. You build only in a zone whose
## heart you claimed, one building to an open tile beside you, paying from your pack and then your
## own stockpiles. Where a kind may stand comes from its BuildingDef (the heart's glow, or not).

const GLOW := 4  # tiles within this many steps of a claimed heart are in its glow
const GIVE_BACK := 2  # taking a building down returns its cost divided by this, rounded down


## The claimed heart's tile in this zone (claimed by `who`), or (-1, -1).
static func heart_of(zone: Zone, who: String) -> Vector2i:
	for eid: String in zone.entities:
		var e: Entity = zone.entities[eid]
		var heart := e.get_part("Sanctuary") as Sanctuary
		if heart != null and e.pos != Zone.CARRIED and heart.claimed_by == who and who != "":
			return e.pos
	return Zone.NO_LURE


## Whether a tile is in the glow of a heart the hero claimed.
static func in_glow(zone: Zone, p: Vector2i) -> bool:
	var heart := heart_of(zone, zone.hero_id)
	return heart != Zone.NO_LURE and TileGrid.distance(heart, p) <= GLOW


## The building that stands on a tile (any of its tiles: walls, doorway, floor or pieces), or null.
static func at(zone: Zone, p: Vector2i) -> Entity:
	for e in every(zone):
		if e.pos == p or (e.get_part("Building") as Building).tiles.has(p):
			return e
	return null


## The building whose core or piece stands on `p` (what you can strike or use there), or null.
static func piece_at(zone: Zone, p: Vector2i) -> Entity:
	for eid in zone.at(p):
		var e: Entity = zone.entities[eid]
		if e.has_part("Building"):
			return e
		var piece := e.get_part("BuildingPiece") as BuildingPiece
		if piece != null and zone.entities.has(piece.of):
			return zone.entities[piece.of]
	return null


static func owned_by(zone: Zone, who: String) -> Array[Entity]:
	var out: Array[Entity] = []
	for e in every(zone):
		if (e.get_part("Building") as Building).owner == who:
			out.append(e)
	return out


## Every building standing in the zone, whoever owns it, in id order. A frozen hub has no hero
## in it, so its dawns go over these rather than the hero's.
static func every(zone: Zone) -> Array[Entity]:
	var out: Array[Entity] = []
	var ids := PackedStringArray(zone.entities.keys())
	ids.sort()
	for eid in ids:
		var e: Entity = zone.entities[eid]
		if e.has_part("Building") and e.pos != Zone.CARRIED:
			out.append(e)
	return out


## Steps from `p` to the nearest tile of building `e`.
static func distance_to(zone: Zone, e: Entity, p: Vector2i) -> int:
	var best := TileGrid.distance(e.pos, p)
	for t: Vector2i in (e.get_part("Building") as Building).tiles:
		best = mini(best, TileGrid.distance(t, p))
	return best


## Whether someone standing on `p` can reach `e`: on it or beside it, or, for a building, beside
## any of its tiles (a stockpile's crate is reached from beside its log stack).
static func within_reach(zone: Zone, e: Entity, p: Vector2i) -> bool:
	if e.pos == p or TileGrid.is_adjacent(e.pos, p):
		return true
	return e.has_part("Building") and distance_to(zone, e, p) <= 1


static func def_of(zone: Zone, e: Entity) -> BuildingDef:
	var b := e.get_part("Building") as Building if e != null else null
	return zone.db.buildings.get(b.kind) as BuildingDef if b != null else null


## Your stockpiles here: buildings whose kind holds things.
static func stockpiles(zone: Zone, who: String) -> Array[Entity]:
	var out: Array[Entity] = []
	for e in owned_by(zone, who):
		var def := def_of(zone, e)
		if def != null and def.holds:
			out.append(e)
	return out


## How many of a material you can draw on: your pack and your stockpiles.
static func available(zone: Zone, who: Entity, bp_id: String) -> int:
	var n := Crafting.count(zone, who, bp_id)
	for pile in stockpiles(zone, who.id):
		n += Crafting.count(zone, pile, bp_id)
	return n


## What is still missing to pay `needs` from pack and stockpiles: {blueprint: count}.
static func missing(zone: Zone, who: Entity, needs: Dictionary) -> Dictionary:
	var out := {}
	for bp_id: String in needs:
		var short := int(needs[bp_id]) - available(zone, who, bp_id)
		if short > 0:
			out[bp_id] = short
	return out


## Uses up `needs`, from the pack first and then each stockpile. False (and nothing used) if short.
static func pay(zone: Zone, who: Entity, needs: Dictionary) -> bool:
	if not missing(zone, who, needs).is_empty():
		return false
	for bp_id: String in needs:
		var left := int(needs[bp_id])
		for holder: Entity in [who] + stockpiles(zone, who.id):
			var take := mini(left, Crafting.count(zone, holder, bp_id))
			if take > 0:
				Crafting.use_up(zone, holder, {bp_id: take})
				left -= take
	return true


## A footprint turned `turn` quarter turns clockwise.
static func shape(def: BuildingDef, turn: int) -> PackedStringArray:
	var rows := def.footprint.duplicate()
	for i in posmod(turn, 4):
		var h := rows.size()
		var w := rows[0].length()
		var out := PackedStringArray()
		for y in w:
			var row := ""
			for x in h:
				row += rows[h - 1 - x][y]
			out.append(row)
		rows = out
	return rows


## Each tile of the footprint with `at` its top-left corner: [{"at": Vector2i, "ch": String}].
static func cells(def: BuildingDef, at: Vector2i, turn: int) -> Array:
	var out: Array = []
	var rows := shape(def, turn)
	for y in rows.size():
		for x in rows[y].length():
			out.append({"at": at + Vector2i(x, y), "ch": rows[y][x]})
	return out


## What building `def_id` with its top-left corner on `at` would do: {ok, reason, cost, missing,
## rules, unlocks, tiles}. `rules` are the placement rules in words, each saying whether it is met.
static func preview(zone: Zone, builder: Entity, def_id: String, at: Vector2i, turn := 0) -> Dictionary:
	var def := zone.db.buildings.get(def_id) as BuildingDef
	if def == null:
		return {"ok": false, "reason": "no_such_building", "cost": {}, "missing": {}, "rules": [], "unlocks": "", "tiles": []}
	var tiles: Array = cells(def, at, turn).map(func(c: Dictionary) -> Vector2i: return c["at"])
	var out := {"ok": false, "reason": "", "cost": def.cost, "missing": missing(zone, builder, def.cost), "rules": [], "unlocks": def.unlocks, "tiles": tiles}
	var glowing := tiles.filter(func(t: Vector2i) -> bool: return in_glow(zone, t)).size()
	match def.placement:
		"in_glow":
			out["rules"].append("Must stand in the heart's glow: %s." % ("yes" if glowing == tiles.size() else "no"))
		"not_in_glow":
			out["rules"].append("Must stand outside the heart's glow: %s." % ("yes" if glowing == 0 else "no"))
	out["reason"] = _refusal(zone, builder, def, tiles, glowing, out["missing"])
	out["ok"] = out["reason"] == ""
	return out


static func _refusal(zone: Zone, builder: Entity, def: BuildingDef, tiles: Array, glowing: int, short: Dictionary) -> String:
	if heart_of(zone, builder.id) == Zone.NO_LURE:
		return "not_your_place"
	if tiles.has(builder.pos):
		return "in_the_way"
	var beside := false
	for t: Vector2i in tiles:
		if not zone.grid.in_bounds(t) or zone.grid.terrain(t) != TileGrid.FLOOR or not zone.at(t).is_empty() or at(zone, t) != null:
			return "occupied"
		beside = beside or TileGrid.is_adjacent(builder.pos, t)
	if not beside:
		return "out_of_reach"
	if def.placement == "in_glow" and glowing < tiles.size():
		return "needs_glow"
	if def.placement == "not_in_glow" and glowing > 0:
		return "not_in_glow"
	if not short.is_empty():
		return "lacks_materials"
	return ""


## Builds `def_id` with its top-left corner on `at`, turned `turn` times. Returns "" or why not.
static func build(zone: Zone, builder: Entity, def_id: String, at: Vector2i, turn := 0) -> String:
	var v := preview(zone, builder, def_id, at, turn)
	if not v["ok"]:
		return str(v["reason"])
	var def: BuildingDef = zone.db.buildings[def_id]
	pay(zone, builder, def.cost)
	var e := raise(zone, builder.id, def_id, at, turn)
	zone.deeds.record("built", zone.turn(), {"actor": builder.id, "target": e.id, "kind": def_id, "credit": DeedLog.CREDIT_PLAYER if builder.id == zone.hero_id else DeedLog.CREDIT_NONE, "intent": "deliberate"})
	return ""


## Puts the building up: walls and the doorway become terrain (the ground they replace is kept), the
## core and each piece stand on their tiles. No checks and no cost; `build` makes both.
static func raise(zone: Zone, owner_id: String, def_id: String, at: Vector2i, turn := 0) -> Entity:
	var def: BuildingDef = zone.db.buildings[def_id]
	var base := "%s_%s_built_" % [zone.id, def_id]
	var n := zone.entities.size()
	while zone.entities.has(base + str(n)):
		n += 1
	var core: Entity = null
	var b: Building = null
	var placed: Array = []
	for c: Dictionary in cells(def, at, turn):
		var ch := str(c["ch"])
		if ch == def.core:
			core = zone.db.blueprints.spawn(def.blueprint, base + str(n))
			b = core.get_part("Building") as Building
			zone.add(core, c["at"])
		elif def.pieces.has(ch):
			placed.append(c)
	for c: Dictionary in cells(def, at, turn):
		var ch := str(c["ch"])
		var t: Vector2i = c["at"]
		b.tiles.append(t)
		if ch == "#" or ch == "+":
			b.ground.append({"at": t, "was": zone.grid.terrain(t)})
			zone.grid.set_terrain(t, TileGrid.TIMBER_WALL if ch == "#" else TileGrid.DOORWAY)
	for i in placed.size():
		var c: Dictionary = placed[i]
		var piece := zone.db.blueprints.spawn(str(def.pieces[str(c["ch"])]), "%s%d_piece_%d" % [base, n, i])
		(piece.get_part("BuildingPiece") as BuildingPiece).of = core.id
		zone.add(piece, c["at"])
		b.pieces.append(piece.id)
	b.kind = def_id
	b.owner = owner_id
	b.turn = posmod(turn, 4)
	var pile := core.get_part("ItemContainer") as ItemContainer
	if pile != null:
		pile.owner = owner_id
	zone.plan_all()
	return core


## Takes down a building of yours that you stand on or beside: the ground comes back, half its
## materials (rounded down) come back to your pack, and what it held goes onto its tile. `eid` may
## name the core or any piece.
static func take_down(zone: Zone, who: Entity, eid: String) -> String:
	var e: Entity = zone.entities.get(eid)
	var piece := e.get_part("BuildingPiece") as BuildingPiece if e != null else null
	if piece != null:
		e = zone.entities.get(piece.of)
	var def := def_of(zone, e)
	if def == null:
		return "not_a_building"
	var b := e.get_part("Building") as Building
	if b.owner != who.id:
		return "not_yours"
	if distance_to(zone, e, who.pos) > 1:
		return "out_of_reach"
	var inv := e.get_part("Inventory") as Inventory
	var spilled := inv != null and not inv.items.is_empty()
	if inv != null:
		for item_id in inv.items.duplicate():
			inv.take_out(item_id)
			(zone.entities[item_id] as Entity).pos = e.pos
	var at_tile := e.pos
	# Whoever lived or worked here has no bed at the hub now: they follow you again (they came
	# with you, and their own day belongs to their own zone).
	var moved := PackedStringArray()
	var people := Array(b.residents)
	if b.worker != "":
		people.append(b.worker)
	for person: String in people:
		if moved.has(person):
			continue
		moved.append(person)
		Hub.move_out(zone, person)
		var brain := (zone.entities[person] as Entity).get_part("Brain") as Brain if zone.entities.has(person) else null
		if brain != null and zone.is_alive(zone.entities[person]) and Hub.home_of(zone, person) == null:
			brain.clear_goals()
			brain.push_goal({"kind": "follow", "leader": who.id})
	for g: Dictionary in b.ground:
		zone.grid.set_terrain(g["at"], str(g["was"]))
		zone.grid.wall_damage.erase(g["at"])
	for piece_id in b.pieces:
		zone.entities.erase(piece_id)
	zone.entities.erase(e.id)
	zone.plan_all()
	var back := {}
	for bp_id: String in def.cost:
		if int(def.cost[bp_id]) / GIVE_BACK > 0:
			back[bp_id] = int(def.cost[bp_id]) / GIVE_BACK
	Crafting.give_made(zone, who, back)
	zone.deeds.record("taken_down", zone.turn(), {"actor": who.id, "target": e.id, "kind": def.id, "at": str(at_tile), "back": back.duplicate(), "spilled": spilled, "moved_out": Array(moved), "credit": DeedLog.CREDIT_PLAYER if who.id == zone.hero_id else DeedLog.CREDIT_NONE, "intent": "deliberate"})
	return ""
