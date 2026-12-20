class_name Factions
extends RefCounted
## Who is hostile to whom (Caves of Qud's faction and temperament table).
## A creature's own feelings about someone override its faction's relation.

const RELATIONS := {"beasts": {"player": -100, "islanders": -100}, "islanders": {"player": 0}}
const PLAYER := "player"
## Factions you have standing with; hurting or killing their people costs it.
const REPUTATION_FACTIONS: PackedStringArray = ["islanders", "mainlanders"]
const NAMES := {"islanders": "Islanders", "mainlanders": "Mainlanders", "beasts": "Beasts", "player": "You"}
const STRIKE_COST := 50  # an unprovoked blow on one of theirs, seen by them
const KILL_COST := 150  # killing one of theirs; word travels
const WITNESS_OPINION := -25


static func faction_of(zone: Zone, e: Entity) -> String:
	if e.id == zone.hero_id:
		return PLAYER
	var brain := e.get_part("Brain") as Brain
	return brain.faction if brain != null else ""


## How a feels about b, from -100 to 100: a's faction's relation to b's faction, plus your
## standing with a's faction / 6 when b is you, plus a's own opinions of b.
static func feeling(zone: Zone, a: Entity, b: Entity) -> int:
	var brain := a.get_part("Brain") as Brain
	if brain == null:
		return 0
	if brain.feelings.has(b.id):
		return int(brain.feelings[b.id])
	return clampi(_base(zone, a, b) + _standing(zone, a, b) + brain.opinion_of(b.id, zone.now), -100, 100)


static func _base(zone: Zone, a: Entity, b: Entity) -> int:
	var mine := faction_of(zone, a)
	var theirs := faction_of(zone, b)
	if mine != "" and mine == theirs:
		return 100
	return int((RELATIONS.get(mine, {}) as Dictionary).get(theirs, 0))


static func _standing(zone: Zone, a: Entity, b: Entity) -> int:
	if b.id != zone.hero_id or zone.hero_data == null:
		return 0
	return zone.hero_data.reputation_with(faction_of(zone, a)) / 6


## Plain lines saying why a feels as it does about b, for hover.
static func reasons(zone: Zone, a: Entity, b: Entity) -> PackedStringArray:
	var out := PackedStringArray()
	var brain := a.get_part("Brain") as Brain
	if brain == null:
		return out
	var mine := faction_of(zone, a)
	out.append("%s start at %d." % [NAMES.get(mine, mine.capitalize()), _base(zone, a, b)])
	if b.id == zone.hero_id and zone.hero_data != null and zone.hero_data.reputation.has(mine):
		var why := PackedStringArray()
		for entry: Dictionary in zone.hero_data.reputation_log:
			if str(entry["faction"]) == mine:
				why.append(str(entry["reason"]))
		out.append("%s: %d (%s), so %+d." % [NAMES.get(mine, mine.capitalize()), zone.hero_data.reputation_with(mine), ", ".join(why), _standing(zone, a, b)])
	for o: Dictionary in brain.opinions_about(b.id, zone.now):
		var left := ""
		if int(o["until"]) >= 0:
			var days := ceili(float(int(o["until"]) - zone.now) / float(Zone.TURNS_PER_DAY * Zone.TICKS_PER_TURN))
			left = " (%d day%s left)" % [days, "" if days == 1 else "s"]
		out.append("%+d: %s%s" % [int(o["value"]), str(o["reason"]), left])
	return out


## True when a would attack b. A follower never attacks its leader, and attacks whatever
## would attack its leader.
static func hostile(zone: Zone, a: Entity, b: Entity) -> bool:
	var brain := a.get_part("Brain") as Brain
	if brain == null or a == b:
		return false
	var lead := brain.leader()
	if lead != "":
		if b.id == lead:
			return false
		var leader: Entity = zone.entities.get(lead)
		if leader != null and zone.is_alive(leader) and _would_attack(zone, b, leader):
			return true
	return _would_attack(zone, a, b)


## The faction and temperament table, with no follower rule.
static func _would_attack(zone: Zone, a: Entity, b: Entity) -> bool:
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


## One word for how a feels about b: hostile, friendly (50 or more) or wary.
static func attitude(zone: Zone, a: Entity, b: Entity) -> String:
	if hostile(zone, a, b):
		return "hostile"
	if feeling(zone, a, b) >= 50:
		return "friendly"
	return "wary"
