class_name TestKit
extends RefCounted
## Q6 replaced the shared Q5 kit (rocks, a noisemaker, a sling) with archetype kits. Tests that
## need one of those things hand it to the hero here instead.


## Gives the hero a new item of each blueprint; returns their ids in order.
static func hand(z: Zone, blueprints: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for bp_id: String in blueprints:
		var item := z.db.blueprints.spawn(bp_id, "test_%s_%d" % [bp_id, z.entities.size()])
		z.give(z.hero(), item)
		out.append(item.id)
	return out


## The Q5 kit: two rocks, a noisemaker, a sling and two sling stones.
static func q5_kit(z: Zone) -> PackedStringArray:
	return hand(z, ["rock", "rock", "noisemaker", "sling", "sling_stone", "sling_stone"])


## Puts up a building of the hero's with its top-left corner as near `near` as its whole footprint
## fits on open, empty floor (no checks beyond that, no cost). For tests that need one standing.
static func raise_near(z: Zone, kind: String, near: Vector2i, turn := 0) -> Entity:
	var def: BuildingDef = z.db.buildings[kind]
	for r in 12:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var at := near + Vector2i(dx, dy)
				var fits := true
				for c: Dictionary in Buildings.cells(def, at, turn):
					var t: Vector2i = c["at"]
					if not z.grid.in_bounds(t) or z.grid.terrain(t) != TileGrid.FLOOR or not z.at(t).is_empty() or Buildings.at(z, t) != null:
						fits = false
						break
				if fits:
					return Buildings.raise(z, z.hero_id, kind, at, turn)
	return null


## An open floor tile just outside building `e` (beside one of its tiles), for the hero to stand on.
static func beside(z: Zone, e: Entity) -> Vector2i:
	var tiles: Array = (e.get_part("Building") as Building).tiles
	for t: Vector2i in tiles:
		for d: Vector2i in TileGrid.NEIGHBOURS:
			var p := t + d
			if not tiles.has(p) and z.grid.in_bounds(p) and not z.grid.blocks_move(p) and z.blocker(p) == "":
				return p
	return e.pos
