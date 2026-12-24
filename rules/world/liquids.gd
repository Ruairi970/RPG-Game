class_name Liquids
extends RefCounted
## Pools of liquid on the ground (Caves of Qud's liquids, a small set). Drams on a tile, several
## liquids at once; a tile holds 100 and more spills to the four neighbours, north, east, south
## then west, each up to 100; past that it runs away. Sea and water tiles are endless seawater.
## A pool's properties come from each liquid that makes up a third or more of it. Whoever stands
## in a pool is coated (wet, oily or bloody) for 10 turns after they leave it.

const TILE_DRAMS := 100
const COAT_TURNS := 10
const SEA_DRAMS := 100000
const SPILL_ORDER: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## Liquid ids are stable; the table is small enough to live here (as Qud's Liquids.xml does).
const KINDS := {
	"water": {"name": "water", "conductive": true, "flammable": false, "coat": "wet", "puts_out": true},
	"seawater": {"name": "seawater", "conductive": true, "flammable": false, "coat": "wet", "puts_out": true},
	"lamp_oil": {"name": "lamp oil", "conductive": false, "flammable": true, "coat": "oily", "flame_point": 250},
	"blood": {"name": "blood", "conductive": false, "flammable": false, "coat": "bloody"},
}
const COATS: PackedStringArray = ["wet", "oily", "bloody"]


## {liquid id: drams} on a tile: the sea's endless seawater, a pool, or {}.
static func at(zone: Zone, p: Vector2i) -> Dictionary:
	var terrain := zone.grid.terrain(p)
	if terrain == TileGrid.WATER or terrain == TileGrid.DEEP_WATER:
		return {"seawater": SEA_DRAMS}
	return (zone.pools.get(p, {}) as Dictionary).duplicate()


static func drams(zone: Zone, p: Vector2i) -> int:
	var total := 0
	for amount: int in at(zone, p).values():
		total += amount
	return total


## The liquid there is most of, or "" (ties go to the first poured).
static func main(zone: Zone, p: Vector2i) -> String:
	var best := ""
	var pool := at(zone, p)
	for id: String in pool:
		if best == "" or int(pool[id]) > int(pool[best]):
			best = id
	return best


## The liquids making up a third or more of the pool there.
static func counted(zone: Zone, p: Vector2i) -> PackedStringArray:
	var out := PackedStringArray()
	var pool := at(zone, p)
	var total := drams(zone, p)
	for id: String in pool:
		if total > 0 and int(pool[id]) * 3 >= total:
			out.append(id)
	return out


static func is_flammable(zone: Zone, p: Vector2i) -> bool:
	return Array(counted(zone, p)).any(func(id: String) -> bool: return bool(KINDS[id]["flammable"]))


static func is_conductive(zone: Zone, p: Vector2i) -> bool:
	return Array(counted(zone, p)).any(func(id: String) -> bool: return bool(KINDS[id]["conductive"]))


## Pours drams of a liquid onto a tile, spilling past 100 into the four neighbours.
static func pour(zone: Zone, p: Vector2i, liquid: String, amount: int) -> void:
	var left := _fill_tile(zone, p, liquid, amount)
	_quench(zone, p, liquid)
	for d in SPILL_ORDER:
		if left <= 0:
			return
		var before := left
		left = _fill_tile(zone, p + d, liquid, left)
		if left < before:
			_quench(zone, p + d, liquid)


## A liquid that puts out fire (water, seawater) cools the tile it lands on.
static func _quench(zone: Zone, p: Vector2i, liquid: String) -> void:
	if bool((KINDS.get(liquid, {}) as Dictionary).get("puts_out", false)):
		zone.heat.erase(p)


## Adds up to the room left on one tile; returns what didn't fit. Pouring into the sea is lost
## in it; walls and off-map tiles take nothing.
static func _fill_tile(zone: Zone, p: Vector2i, liquid: String, amount: int) -> int:
	if not zone.grid.in_bounds(p) or zone.grid.blocks_move(p) and zone.grid.terrain(p) != TileGrid.DEEP_WATER:
		return amount
	var terrain := zone.grid.terrain(p)
	if terrain == TileGrid.WATER or terrain == TileGrid.DEEP_WATER:
		return 0
	var room := TILE_DRAMS - drams(zone, p)
	var put := mini(room, amount)
	if put > 0:
		var pool: Dictionary = zone.pools.get(p, {})
		pool[liquid] = int(pool.get(liquid, 0)) + put
		zone.pools[p] = pool
	return amount - put


## Takes up to `amount` drams of one liquid off a tile (the sea never runs dry).
static func take(zone: Zone, p: Vector2i, liquid: String, amount: int) -> int:
	var pool := at(zone, p)
	var got := mini(amount, int(pool.get(liquid, 0)))
	if zone.pools.has(p):
		var stored: Dictionary = zone.pools[p]
		stored[liquid] = int(stored.get(liquid, 0)) - got
		if int(stored[liquid]) <= 0:
			stored.erase(liquid)
		if stored.is_empty():
			zone.pools.erase(p)
	return got


## Coats a creature standing in a pool with its main liquid: wet rinses oil and blood off.
static func coat(zone: Zone, e: Entity) -> void:
	if e.pos == Zone.CARRIED or not e.has_part("Anatomy"):
		return
	var liquid := main(zone, e.pos)
	if liquid == "":
		return
	var kind := str(KINDS[liquid]["coat"])
	var fx := Effects.of(e)
	if kind == "wet":
		fx.remove("oily")
		fx.remove("bloody")
	fx.remove(kind)
	fx.add({"kind": kind, "turns": COAT_TURNS, "liquid": liquid})
	e.fire(GameEvent.new(&"coated", {"zone": zone, "liquid": liquid}))


## "Water and lamp oil (100 drams): it will burn; it carries lightning." or "".
static func describe(zone: Zone, p: Vector2i) -> String:
	var pool := at(zone, p)
	if pool.is_empty():
		return ""
	var names := PackedStringArray()
	for id: String in pool:
		names.append(str(KINDS[id]["name"]))
	var text := " and ".join(names)
	text = text.substr(0, 1).to_upper() + text.substr(1)
	var amount := drams(zone, p)
	var head := "%s (%d drams)" % [text, amount] if amount < SEA_DRAMS else text
	var traits := PackedStringArray()
	if Fire.burning(zone, p):
		traits.append("burning")
	elif is_flammable(zone, p):
		traits.append("it will burn")
	if is_conductive(zone, p):
		traits.append("it carries lightning")
	return head + (": " + "; ".join(traits) + "." if not traits.is_empty() else ".")
