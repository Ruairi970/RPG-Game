class_name Spoils
extends RefCounted
## Spoiled blows (Q8.1, Wake Duelist): an attack a creature showed at the hero that never lands
## because the hero stepped out of its reach, or killed the attacker first. Recorded as a
## "spoiled" deed with the hero's credit; the path feed reads it.


static func _record(zone: Zone, attacker: Entity, how: String) -> void:
	zone.deeds.record("spoiled", zone.turn(), {"actor": zone.hero_id, "target": attacker.id, "target_kind": attacker.blueprint, "how": how, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})


## The hero killed `victim` while its blow at the hero was on show.
static func on_killed(zone: Zone, victim: Entity, killer: Entity) -> void:
	if killer == null or killer.id != zone.hero_id:
		return
	var it := zone.intent_of(victim.id)
	if not bool(it.get("ready", false)) or not ["melee", "ranged"].has(str(it.get("kind", ""))):
		return
	var at_hero := str(it.get("target", "")) == zone.hero_id
	if not at_hero and it.has("tiles") and zone.hero() != null:
		at_hero = (it["tiles"] as Array).has(zone.hero().pos)
	if at_hero:
		_record(zone, victim, "killed")


## A shown melee blow at the hero whose target is no longer in reach.
static func on_melee_out_of_reach(zone: Zone, attacker: Entity, target: Entity) -> void:
	if target != null and target.id == zone.hero_id and zone.is_alive(target) and not TileGrid.is_adjacent(attacker.pos, target.pos):
		_record(zone, attacker, "stepped_away")


## A shown shot at the hero that found the tile empty.
static func on_shot_missed(zone: Zone, attacker: Entity, intent: Dictionary) -> void:
	if str(intent.get("target", "")) == zone.hero_id:
		_record(zone, attacker, "stepped_away")
