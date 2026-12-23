class_name Hub
extends RefCounted
## Life at a hub: beds and sleep. Sleeping passes the night the way a frozen zone's time passes
## (Zone.catch_up): people go where their morning puts them, torches burn down, fires cool.

const WAKE := 6 * 60  # minute of the day you wake
const BED_FROM := 18 * 60  # you can't sleep before this in the day
const HEAL := 2  # each part that isn't crippled heals this much in a night


## The tick count of the next 06:00: this morning's if it is still before six, else tomorrow's.
static func next_morning(zone: Zone) -> int:
	var minute := zone.minute_of_day()
	var turns := WAKE - minute if minute < WAKE else Zone.TURNS_PER_DAY - minute + WAKE
	return (zone.turn() + turns) * Zone.TICKS_PER_TURN


## Beds in a building, and how many no resident has taken.
static func beds_free(zone: Zone, e: Entity) -> int:
	var def := Buildings.def_of(zone, e)
	if def == null:
		return 0
	return def.beds - (e.get_part("Building") as Building).residents.size()


## Why `sleeper` can't sleep in `shelter_id` now, or "".
static func sleep_refusal(zone: Zone, sleeper: Entity, shelter_id: String) -> String:
	var e: Entity = zone.entities.get(shelter_id)
	var def := Buildings.def_of(zone, e)
	if def == null or def.beds <= 0:
		return "no_bed_here"
	if (e.get_part("Building") as Building).owner != sleeper.id:
		return "not_yours"
	if e.pos != sleeper.pos and not TileGrid.is_adjacent(sleeper.pos, e.pos):
		return "out_of_reach"
	var minute := zone.minute_of_day()
	if minute >= WAKE and minute < BED_FROM:
		return "too_early_to_sleep"
	for eid in zone.actors():
		var other: Entity = zone.entities[eid]
		if other != sleeper and Factions.hostile(zone, other, sleeper) and TileGrid.distance(other.pos, sleeper.pos) <= Zone.SIGHT_RADIUS and zone.grid.can_see(sleeper.pos, other.pos):
			return "hostile_in_sight"
	if beds_free(zone, e) <= 0:
		return "no_free_bed"
	return ""


## Sleeps the night in a shelter. Returns "" or why not.
static func sleep(zone: Zone, sleeper: Entity, shelter_id: String) -> String:
	var why := sleep_refusal(zone, sleeper, shelter_id)
	if why != "":
		return why
	var shelter: Entity = zone.entities[shelter_id]
	var from_turn := zone.turn()
	zone.catch_up(next_morning(zone))
	zone.next_at[sleeper.id] = zone.now
	_heal(zone, sleeper, _healing_near(zone, shelter))
	zone.deeds.record("slept", zone.turn(), {"actor": sleeper.id, "target": shelter_id, "turns": zone.turn() - from_turn, "credit": DeedLog.CREDIT_PLAYER if sleeper.id == zone.hero_id else DeedLog.CREDIT_NONE})
	return ""


## The best healing a building near the shelter gives: "full" or "".
static func _healing_near(zone: Zone, shelter: Entity) -> String:
	for e in Buildings.owned_by(zone, (shelter.get_part("Building") as Building).owner):
		var def := Buildings.def_of(zone, e)
		if def != null and def.heals == "full" and TileGrid.distance(e.pos, shelter.pos) <= def.heal_reach:
			return "full"
	return ""


## A night's healing: every part that isn't crippled heals HEAL, or fully with "full". What lasts
## turns (bleeding, a daze, a coat of oil) has run out by morning.
static func _heal(zone: Zone, sleeper: Entity, healing: String) -> void:
	var anatomy := sleeper.get_part("Anatomy") as Anatomy
	if anatomy != null:
		for part: BodyPart in anatomy.body.parts.values():
			if part.is_crippled():
				continue
			part.hp = part.max_hp if healing == "full" else mini(part.max_hp, part.hp + HEAL)
			for wound in ["critical", "deaths_door"]:
				if part.wounds.has(wound):
					part.wounds.remove_at(part.wounds.find(wound))
	var fx := sleeper.get_part("Effects") as Effects
	if fx != null:
		fx.list = fx.list.filter(func(f: Dictionary) -> bool: return not f.has("turns"))
