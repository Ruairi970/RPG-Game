class_name Walls
extends RefCounted
## Walls that take blows (Caves of Qud's walls have hit points). Stone walls have AV 6 and 30 HP,
## field walls (low walls) AV 2 and 8 HP. A blow uses the penetration rule; axes and picks add 2
## PV against walls. A blow that can't penetrate is refused, so no turn is wasted. A broken wall
## becomes rubble. The damage done so far is kept on the grid and saved.

const STATS := {TileGrid.WALL: {"av": 6, "hp": 30, "name": "stone wall"}, TileGrid.LOW_WALL: {"av": 2, "hp": 8, "name": "field wall"}, TileGrid.TIMBER_WALL: {"av": 3, "hp": 12, "name": "timber wall"}}
const DIGGER_BONUS := 2
const DIGGERS: PackedStringArray = ["axe", "pick"]


static func is_wall(zone: Zone, p: Vector2i) -> bool:
	return zone.grid.in_bounds(p) and STATS.has(zone.grid.terrain(p))


## Hit points the wall has left, or 0 if it isn't one.
static func hp(zone: Zone, p: Vector2i) -> int:
	if not is_wall(zone, p):
		return 0
	return int(STATS[zone.grid.terrain(p)]["hp"]) - int(zone.grid.wall_damage.get(p, 0))


## {ok, reason, name, weapon, pv, av, pens, damage, hp, max_hp}. Reach is checked by the action.
static func preview(zone: Zone, attacker: Entity, p: Vector2i) -> Dictionary:
	if not is_wall(zone, p):
		return {"ok": false, "reason": "not_a_wall"}
	var stats: Dictionary = STATS[zone.grid.terrain(p)]
	var w := Combat.weapon(attacker, zone)
	var pv := mini(int(w["pv"]), int(w["max_pv"]))
	if DIGGERS.has(str(w["class"])):
		pv += DIGGER_BONUS
	var pens := Combat.penetrations(pv, int(stats["av"]))
	return {"ok": pens > 0, "reason": "" if pens > 0 else "wont_dent", "name": stats["name"], "weapon": w["name"], "pv": pv, "av": stats["av"], "pens": pens, "damage": pens * int(w["damage"]), "hp": hp(zone, p), "max_hp": stats["hp"]}


## "Your pick: PV 6 against AV 6, 3 a blow; the wall has 30 of 30 left (10 blows)."
static func explain(zone: Zone, attacker: Entity, p: Vector2i) -> String:
	var b := preview(zone, attacker, p)
	if not b.has("pv"):
		return ""
	var head := "Your %s: PV %d against AV %d" % [str(b["weapon"]).to_lower(), int(b["pv"]), int(b["av"])]
	if int(b["damage"]) <= 0:
		return head + ", it won't dent the %s." % b["name"]
	var blows := ceili(float(b["hp"]) / float(b["damage"]))
	return head + ", %d a blow; the wall has %d of %d left (%d blow%s)." % [int(b["damage"]), int(b["hp"]), int(b["max_hp"]), blows, "" if blows == 1 else "s"]


## Strikes the wall at p. Returns "" or the reason it can't.
static func smash(zone: Zone, attacker: Entity, p: Vector2i) -> String:
	var b := preview(zone, attacker, p)
	if not b["ok"]:
		return str(b["reason"])
	zone.grid.wall_damage[p] = int(zone.grid.wall_damage.get(p, 0)) + int(b["damage"])
	var broke := hp(zone, p) <= 0
	if broke:
		zone.grid.wall_damage.erase(p)
		zone.grid.set_terrain(p, TileGrid.RUBBLE)
	zone.deeds.record("wall_broken" if broke else "wall_struck", zone.turn(), {"actor": attacker.id, "target": str(p), "damage": b["damage"], "credit": DeedLog.CREDIT_PLAYER if attacker.id == zone.hero_id else DeedLog.CREDIT_NONE, "intent": "deliberate"})
	return ""
