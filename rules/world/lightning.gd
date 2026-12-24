class_name Lightning
extends RefCounted
## A bolt from a storm glass (Caves of Qud's electricity, made deterministic). It strikes a tile
## in sight within the glass's range. On a dry tile it hits whoever stands there for 5. On a
## conductive tile (water, the sea, or a wet creature's tile) it runs through every connected
## conductive tile up to 12 steps away and hits every creature there for 4, the user included.
## The preview names everyone it would hit before you fire.

const DRY_DAMAGE := 5
const ARC_DAMAGE := 4
const ARC_REACH := 12


## {ok, reason, hits: [entity ids], tiles: [Vector2i], damage, conductive}.
static func preview(zone: Zone, user: Entity, item_id: String, to: Vector2i) -> Dictionary:
	var out := {"ok": false, "reason": "", "hits": [], "tiles": [], "damage": 0, "conductive": false}
	var item: Entity = zone.entities.get(item_id)
	var inv := user.get_part("Inventory") as Inventory if user != null else null
	var glass := item.get_part("StormGlass") as StormGlass if item != null else null
	if item == null or inv == null or not inv.items.has(item_id):
		out["reason"] = "not_carried"
	elif glass == null:
		out["reason"] = "not_a_storm_glass"
	elif glass.charges <= 0:
		out["reason"] = "no_charge"
	elif not zone.grid.in_bounds(to) or TileGrid.distance(user.pos, to) > glass.range:
		out["reason"] = "too_far"
	elif not zone.grid.can_see(user.pos, to):
		out["reason"] = "out_of_sight"
	if out["reason"] != "":
		return out
	out["ok"] = true
	out["conductive"] = conducts(zone, to)
	out["tiles"] = _connected(zone, to) if out["conductive"] else [to]
	out["damage"] = ARC_DAMAGE if out["conductive"] else DRY_DAMAGE
	for e: Entity in zone.entities.values():
		if e.has_part("Anatomy") and zone.is_alive(e) and e.pos != Zone.CARRIED and (out["tiles"] as Array).has(e.pos):
			(out["hits"] as Array).append(e.id)
	return out


## Fires the glass. Returns "" or the reason it can't.
static func discharge(zone: Zone, user: Entity, item_id: String, to: Vector2i) -> String:
	var shot := preview(zone, user, item_id, to)
	if not shot["ok"]:
		return str(shot["reason"])
	var glass := (zone.entities[item_id] as Entity).get_part("StormGlass") as StormGlass
	glass.charges -= 1
	glass.last_dawn = StormGlass.dawn_index(zone.turn())
	for eid: String in shot["hits"]:
		var victim: Entity = zone.entities[eid]
		var ev := victim.fire(GameEvent.new(&"discharged", {"zone": zone, "by": user.id, "damage": int(shot["damage"])}))
		if not ev.vetoed:
			var was := zone.means
			zone.means = "lightning"
			zone.hurt(victim, "torso", int(ev.data["damage"]), user)
			zone.means = was
	var powers := user.get_part("SystemPowers") as SystemPowers
	if powers != null and powers.discharge_energy > 0:
		powers.energy = mini(powers.max_energy, powers.energy + powers.discharge_energy)
	zone.deeds.record("discharged", zone.turn(), {"actor": user.id, "target": str(to), "hits": (shot["hits"] as Array).duplicate(), "credit": DeedLog.CREDIT_PLAYER if user.id == zone.hero_id else DeedLog.CREDIT_NONE, "intent": "deliberate"})
	return ""


## Water, the sea, or a tile where a wet creature stands.
static func conducts(zone: Zone, p: Vector2i) -> bool:
	if not zone.grid.in_bounds(p):
		return false
	if Liquids.is_conductive(zone, p):
		return true
	for e: Entity in zone.entities.values():
		if e.pos == p and e.has_part("Anatomy"):
			var fx := e.get_part("Effects") as Effects
			if fx != null and fx.has("wet"):
				return true
	return false


## Every conductive tile joined to `from` (four ways), up to ARC_REACH steps away.
static func _connected(zone: Zone, from: Vector2i) -> Array:
	var seen := {from: 0}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var p: Vector2i = queue.pop_front()
		if int(seen[p]) >= ARC_REACH:
			continue
		for d in TileGrid.NEIGHBOURS:
			var q: Vector2i = p + d
			if not seen.has(q) and conducts(zone, q):
				seen[q] = int(seen[p]) + 1
				queue.append(q)
	return seen.keys()
