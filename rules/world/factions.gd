class_name Factions
extends RefCounted
## Who is hostile to whom (Caves of Qud's faction and temperament table).
## A creature's own feelings about someone override its faction's relation.

const RELATIONS := {"beasts": {"player": -100, "islanders": -100}, "islanders": {"player": 0}}
const PLAYER := "player"


static func faction_of(zone: Zone, e: Entity) -> String:
	if e.id == zone.hero_id:
		return PLAYER
	var brain := e.get_part("Brain") as Brain
	return brain.faction if brain != null else ""


## How a feels about b, from -100 to 100.
static func feeling(zone: Zone, a: Entity, b: Entity) -> int:
	var brain := a.get_part("Brain") as Brain
	if brain == null:
		return 0
	if brain.feelings.has(b.id):
		return int(brain.feelings[b.id])
	var mine := faction_of(zone, a)
	var theirs := faction_of(zone, b)
	if mine != "" and mine == theirs:
		return 100
	return int((RELATIONS.get(mine, {}) as Dictionary).get(theirs, 0))


## True when a would attack b.
static func hostile(zone: Zone, a: Entity, b: Entity) -> bool:
	var brain := a.get_part("Brain") as Brain
	if brain == null or a == b:
		return false
	var f := feeling(zone, a, b)
	match brain.temperament:
		"aggressive":
			return f <= 0
		"neutral":
			return f <= -50
	return false
