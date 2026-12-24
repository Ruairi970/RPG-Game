class_name Fire
extends RefCounted
## Fire (Caves of Qud's temperature model). Every creature and every pool has a temperature, 25
## at rest; at or above its flame point it burns. Each turn, a burning pool heats whoever stands
## in it and each flammable pool beside it by 150 and uses 4 drams of fuel; it holds its heat
## while the fuel lasts. Burning creatures take 1 + (degrees over) / 200 to the torso, and 1 to
## each leg while they stand in fire. Everything else cools toward 25 by the larger of a
## fiftieth of the difference and 5. Oily creatures take half again as much heat; wet ones half.
## Fire never spreads over bare ground: only through flammable pools and what stands in them.

const REST := 25
const TORCH_HEAT := 400
const POOL_HEAT := 150
const FUEL_PER_TURN := 4
const MIN_COOLING := 5
const NEVER := -1


## The creature's Temperature, added at rest if it has none yet.
static func temperature(e: Entity) -> Temperature:
	var t := e.get_part("Temperature") as Temperature
	if t == null:
		t = e.add_part(PartRegistry.create("Temperature")) as Temperature
	return t


static func is_burning(e: Entity) -> bool:
	var t := e.get_part("Temperature") as Temperature
	return t != null and t.flame_point != NEVER and t.temperature >= t.flame_point


## Damage a burning creature takes to its torso each turn: 1 + (degrees over) / 200, or 0.
static func burn_damage(e: Entity) -> int:
	if not is_burning(e):
		return 0
	var t := e.get_part("Temperature") as Temperature
	return 1 + (t.temperature - t.flame_point) / 200


## "Burning: 2 a turn", or "". With the zone, a creature standing in fire counts its legs too.
static func describe(e: Entity, zone: Zone = null) -> String:
	var n := burn_damage(e)
	if n > 0 and zone != null and burning(zone, e.pos):
		for part_id: String in (e.get_part("Anatomy") as Anatomy).body.parts.keys():
			if part_id.begins_with("leg"):
				n += 1
	return "Burning: %d a turn" % n if n > 0 else ""


## Heats a creature, scaled by what coats it: oily x1.5, wet x0.5. Fires heat_applied first:
## a part may change the amount or veto it.
static func heat(_zone: Zone, e: Entity, amount: int, by: String) -> void:
	var t := temperature(e)
	if t.flame_point == NEVER:
		return
	var fx := e.get_part("Effects") as Effects
	if fx != null and fx.has("oily"):
		amount = amount * 3 / 2
	elif fx != null and fx.has("wet"):
		amount = amount / 2
	var ev := e.fire(GameEvent.new(&"heat_applied", {"zone": _zone, "amount": amount, "by": by}))
	if ev.vetoed:
		return
	t.temperature += int(ev.data["amount"])
	if by != "":
		t.by = by


static func heat_at(zone: Zone, p: Vector2i) -> int:
	return int((zone.heat.get(p, {}) as Dictionary).get("t", REST))


## The lowest flame point among the flammable liquids that count in the pool, or NEVER.
static func flame_point_at(zone: Zone, p: Vector2i) -> int:
	var best := NEVER
	for id: String in Liquids.counted(zone, p):
		var fp := int(Liquids.KINDS[id].get("flame_point", NEVER))
		if fp != NEVER and (best == NEVER or fp < best):
			best = fp
	return best


static func burning(zone: Zone, p: Vector2i) -> bool:
	var fp := flame_point_at(zone, p)
	return fp != NEVER and heat_at(zone, p) >= fp


## Heat put on a tile (a torch applied or landing there): the pool and everyone on it.
static func apply(zone: Zone, p: Vector2i, amount: int, by: String) -> void:
	_heat_tile(zone, p, amount, by)
	for e: Entity in _on(zone, p):
		heat(zone, e, amount, by)


## One turn of fire. Returns false once nothing is hotter than rest (nothing left to do).
static func tick(zone: Zone) -> bool:
	var alight: Array[Vector2i] = []
	for p: Vector2i in zone.heat:
		if burning(zone, p):
			alight.append(p)
	for p in alight:
		var by := str(zone.heat[p].get("by", ""))
		for e: Entity in _on(zone, p):
			heat(zone, e, POOL_HEAT, by)
		for d in TileGrid.NEIGHBOURS:
			if not alight.has(p + d) and Liquids.is_flammable(zone, p + d):
				_heat_tile(zone, p + d, POOL_HEAT, by)
		_burn_fuel(zone, p)
	var hot := false
	for e: Entity in zone.entities.values():
		var t := e.get_part("Temperature") as Temperature
		if t == null or e.pos == Zone.CARRIED:
			continue
		if zone.is_alive(e) and e.has_part("Anatomy"):
			_burn(zone, e, t)
		t.temperature = _cooled(t.temperature)
		if t.temperature == REST:
			t.by = ""
		hot = hot or t.temperature != REST
	for p: Vector2i in zone.heat.keys():
		if alight.has(p) and burning(zone, p):
			hot = true
			continue  # a pool holds its heat while its fuel lasts
		zone.heat[p]["t"] = _cooled(heat_at(zone, p))
		if heat_at(zone, p) == REST:
			zone.heat.erase(p)
		else:
			hot = true
	return hot


static func _burn(zone: Zone, e: Entity, t: Temperature) -> void:
	var n := burn_damage(e)
	if n <= 0:
		return
	var by: Entity = zone.entities.get(t.by)
	var total := n
	zone.deeds.record("burned", zone.turn(), {"actor": t.by, "target": e.id, "damage": 0, "credit": DeedLog.CREDIT_NONE})
	var told: Dictionary = zone.deeds.entries[-1]
	var was := zone.means
	zone.means = "fire"
	zone.hurt(e, "torso", n, by)
	if burning(zone, e.pos):
		var body := (e.get_part("Anatomy") as Anatomy).body
		for part_id: String in body.parts.keys():
			if part_id.begins_with("leg") and zone.is_alive(e):
				zone.hurt(e, part_id, 1, by)
				total += 1
	zone.means = was
	told["damage"] = total


static func _cooled(t: int) -> int:
	if t == REST:
		return REST
	var step := maxi(absi(t - REST) / 50, MIN_COOLING)
	return maxi(REST, t - step) if t > REST else mini(REST, t + step)


static func _heat_tile(zone: Zone, p: Vector2i, amount: int, by: String) -> void:
	if not zone.grid.in_bounds(p):
		return
	var entry: Dictionary = zone.heat.get(p, {"t": REST, "by": ""})
	entry["t"] = int(entry["t"]) + amount
	if by != "":
		entry["by"] = by
	zone.heat[p] = entry


static func _burn_fuel(zone: Zone, p: Vector2i) -> void:
	for id: String in Liquids.at(zone, p):
		if bool(Liquids.KINDS[id]["flammable"]):
			Liquids.take(zone, p, id, FUEL_PER_TURN)
			return


## Creatures standing on the tile.
static func _on(zone: Zone, p: Vector2i) -> Array[Entity]:
	var out: Array[Entity] = []
	for e: Entity in zone.entities.values():
		if e.pos == p and e.has_part("Anatomy"):
			out.append(e)
	return out
