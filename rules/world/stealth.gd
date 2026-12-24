class_name Stealth
extends RefCounted
## Noticing and sneaking (Ruairi 2026-12-20 17:29). Qud has no player stealth, so this borrows
## Cataclysm's, without dice: a watcher notices someone within its sight, capped by the light
## on their tile (see Light), and in its line of sight. While the hero sneaks the range drops by
## 2 (by 1 if they are Loud), never below 1. By day, not sneaking, nothing changes from Q5.

const SNEAK_CUT := 2
const LOUD_CUT := 1


static func sneaking(e: Entity) -> bool:
	var stance := e.get_part("Stance") as Stance
	return stance != null and stance.sneaking


## Starts or stops sneaking.
static func toggle(e: Entity) -> void:
	var stance := e.get_part("Stance") as Stance
	if stance == null:
		stance = PartRegistry.create("Stance") as Stance
		e.add_part(stance)
	stance.sneaking = not stance.sneaking


## How close `target` must be before `watcher` notices it, in tiles. `as_sneaking` asks
## "what if": 1 as if sneaking, 0 as if not, -1 (default) as things are.
static func notice_range(zone: Zone, watcher: Entity, target: Entity, as_sneaking := -1) -> int:
	var brain := watcher.get_part("Brain") as Brain
	var own := brain.sight if brain != null and brain.sight > 0 else Zone.SIGHT_RADIUS
	var reach := Light.sight_to(zone, watcher, target.pos, own)
	var sneaks := sneaking(target) if as_sneaking < 0 else as_sneaking == 1
	if target.id == zone.hero_id and sneaks:
		var loud := zone.hero_data != null and zone.hero_data.has_effect(zone.db, "loud")
		reach = maxi(1, reach - (LOUD_CUT if loud else SNEAK_CUT))
	return reach


## Whether `watcher` notices `target` now: in range and in line of sight.
## Whether `watcher` is hunting `target` (has a kill or hunt goal on it).
static func hunting(watcher: Entity, target_id: String) -> bool:
	var brain := watcher.get_part("Brain") as Brain
	if brain == null:
		return false
	for g: Dictionary in brain.goals:
		if (str(g["kind"]) == "kill" or str(g["kind"]) == "hunt") and str(g.get("target", "")) == target_id:
			return true
	return false


static func can_notice(zone: Zone, watcher: Entity, target: Entity) -> bool:
	return TileGrid.distance(watcher.pos, target.pos) <= notice_range(zone, watcher, target) and zone.grid.can_see(watcher.pos, target.pos)
