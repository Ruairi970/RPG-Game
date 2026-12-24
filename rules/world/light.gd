class_name Light
extends RefCounted
## Daylight and darkness (Caves of Qud's light). Daylight runs 06:00 to 20:59, dusk to 21:59 and
## night to 05:59. Outside light, nobody sees past the cap: 4 tiles at dusk, 2 at night. A lit
## tile, or any tile by day, is seen as far as the viewer's own sight.

const NO_CAP := -1
const DAWN := 6 * 60
const DUSK := 21 * 60
const NIGHT := 22 * 60
const DUSK_CAP := 4
const NIGHT_CAP := 2


static func phase(minute: int) -> String:
	if minute >= DAWN and minute < DUSK:
		return "day"
	return "dusk" if minute >= DUSK and minute < NIGHT else "night"


## How far anyone sees outside light at this minute, or NO_CAP by day.
static func ambient_cap(minute: int) -> int:
	match phase(minute):
		"day":
			return NO_CAP
		"dusk":
			return DUSK_CAP
	return NIGHT_CAP


## Where a thing is: its tile, or the tile of whoever carries it.
static func where(zone: Zone, e: Entity) -> Vector2i:
	if e.pos != Zone.CARRIED:
		return e.pos
	for other: Entity in zone.entities.values():
		var inv := other.get_part("Inventory") as Inventory
		if inv != null and inv.items.has(e.id):
			return where(zone, other)
	return Zone.CARRIED


## Every lit light source's tile and radius: [[Vector2i, int], ...], in entity order.
static func sources(zone: Zone) -> Array:
	var out: Array = []
	for e: Entity in zone.entities.values():
		var flame := e.get_part("LightSource") as LightSource
		if flame != null and flame.lit:
			var at := where(zone, e)
			if at != Zone.CARRIED:
				var radius := flame.radius
				# Glasswright (carried_light tag): what the hero carries lights further.
				var hero := zone.hero()
				if e.pos == Zone.CARRIED and hero != null and zone.hero_data != null and (hero.get_part("Inventory") as Inventory) != null and (hero.get_part("Inventory") as Inventory).items.has(e.id):
					radius += zone.hero_data.mod(zone.db, "carried_light")
				out.append([at, radius])
	return out


## Whether a lit source reaches this tile: within its radius and in its line of sight.
static func is_lit(zone: Zone, p: Vector2i) -> bool:
	for src: Array in sources(zone):
		var at: Vector2i = src[0]
		if TileGrid.distance(at, p) <= int(src[1]) and (at == p or zone.grid.can_see(at, p)):
			return true
	return false


## How far `viewer` sees something on tile `p`, given its own sight. The hero's light traits
## (Night-eyed light:2, Night-blind light:-1) move the cap; creatures (viewer null or not the
## hero) get the plain cap.
static func sight_to(zone: Zone, viewer: Entity, p: Vector2i, own_sight: int) -> int:
	var cap := ambient_cap(zone.minute_of_day())
	if cap == NO_CAP or is_lit(zone, p):
		return own_sight
	if viewer != null and viewer.id == zone.hero_id and zone.hero_data != null:
		cap += zone.hero_data.mod(zone.db, "light")
	return clampi(cap, 0, own_sight)
