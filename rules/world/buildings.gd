class_name Buildings
extends RefCounted
## Building at a hub: Cataclysm's construction on a Loop Hero camp. You build only in a zone whose
## heart you claimed, one building to an open tile beside you, paying from your pack and then your
## own stockpiles. Where a kind may stand comes from its BuildingDef (the heart's glow, or not).

const GLOW := 3  # tiles within this many steps of a claimed heart are in its glow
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


## The building standing on a tile, or null.
static func at(zone: Zone, p: Vector2i) -> Entity:
	for eid in zone.at(p):
		var e: Entity = zone.entities[eid]
		if e.has_part("Building"):
			return e
	return null


## Every building in the zone that `who` owns, in a stable order.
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


## What building `def_id` on `at` would do: {ok, reason, cost, missing, rules, unlocks}. `rules` are
## the placement rules in words, each saying whether this tile meets it.
static func preview(zone: Zone, builder: Entity, def_id: String, at: Vector2i) -> Dictionary:
	var def := zone.db.buildings.get(def_id) as BuildingDef
	if def == null:
		return {"ok": false, "reason": "no_such_building", "cost": {}, "missing": {}, "rules": [], "unlocks": ""}
	var out := {"ok": false, "reason": "", "cost": def.cost, "missing": missing(zone, builder, def.cost), "rules": [], "unlocks": def.unlocks}
	var glow := in_glow(zone, at)
	match def.placement:
		"in_glow":
			out["rules"].append("Must stand in the heart's glow: %s." % ("yes" if glow else "no"))
		"not_in_glow":
			out["rules"].append("Must stand outside the heart's glow: %s." % ("yes" if not glow else "no"))
	out["reason"] = _refusal(zone, builder, def, at, out["missing"])
	out["ok"] = out["reason"] == ""
	return out


static func _refusal(zone: Zone, builder: Entity, def: BuildingDef, at: Vector2i, short: Dictionary) -> String:
	if heart_of(zone, builder.id) == Zone.NO_LURE:
		return "not_your_place"
	if not zone.grid.in_bounds(at) or zone.grid.blocks_move(at) or not zone.at(at).is_empty():
		return "occupied"
	if not TileGrid.is_adjacent(builder.pos, at):
		return "out_of_reach"
	if def.placement == "in_glow" and not in_glow(zone, at):
		return "needs_glow"
	if def.placement == "not_in_glow" and in_glow(zone, at):
		return "not_in_glow"
	if not short.is_empty():
		return "lacks_materials"
	return ""


## Builds `def_id` on `at`. Returns "" or why not.
static func build(zone: Zone, builder: Entity, def_id: String, at: Vector2i) -> String:
	var v := preview(zone, builder, def_id, at)
	if not v["ok"]:
		return str(v["reason"])
	var def: BuildingDef = zone.db.buildings[def_id]
	pay(zone, builder, def.cost)
	var n := zone.entities.size()
	while zone.entities.has("%s_%s_built_%d" % [zone.id, def_id, n]):
		n += 1
	var e := zone.db.blueprints.spawn(def.blueprint, "%s_%s_built_%d" % [zone.id, def_id, n])
	var b := e.get_part("Building") as Building
	b.kind = def_id
	b.owner = builder.id
	var pile := e.get_part("ItemContainer") as ItemContainer
	if pile != null:
		pile.owner = builder.id
	zone.add(e, at)
	zone.deeds.record("built", zone.turn(), {"actor": builder.id, "target": e.id, "kind": def_id, "credit": DeedLog.CREDIT_PLAYER if builder.id == zone.hero_id else DeedLog.CREDIT_NONE, "intent": "deliberate"})
	return ""


## Takes down a building of yours beside you: half its materials (rounded down) come back to your
## pack, and what a stockpile held goes onto its tile.
static func take_down(zone: Zone, who: Entity, eid: String) -> String:
	var e: Entity = zone.entities.get(eid)
	var def := def_of(zone, e)
	if def == null:
		return "not_a_building"
	if (e.get_part("Building") as Building).owner != who.id:
		return "not_yours"
	if not TileGrid.is_adjacent(who.pos, e.pos):
		return "out_of_reach"
	var inv := e.get_part("Inventory") as Inventory
	var spilled := inv != null and not inv.items.is_empty()
	if inv != null:
		for item_id in inv.items.duplicate():
			inv.take_out(item_id)
			(zone.entities[item_id] as Entity).pos = e.pos
	var at := e.pos
	var b := e.get_part("Building") as Building
	for resident in b.residents.duplicate():
		Hub.move_out(zone, resident)
	if b.worker != "":
		Hub.move_out(zone, b.worker)
	zone.entities.erase(eid)
	zone.plan_all()
	var back := {}
	for bp_id: String in def.cost:
		if int(def.cost[bp_id]) / GIVE_BACK > 0:
			back[bp_id] = int(def.cost[bp_id]) / GIVE_BACK
	Crafting.give_made(zone, who, back)
	zone.deeds.record("taken_down", zone.turn(), {"actor": who.id, "target": eid, "kind": def.id, "at": str(at), "back": back.duplicate(), "spilled": spilled, "credit": DeedLog.CREDIT_PLAYER if who.id == zone.hero_id else DeedLog.CREDIT_NONE, "intent": "deliberate"})
	return ""
