class_name Hub
extends RefCounted
## Life at a hub: beds and sleep. Sleeping passes the night the way a frozen zone's time passes
## (Zone.catch_up): people go where their morning puts them, torches burn down, fires cool.

const WAKE := 6 * 60  # minute of the day you wake
const BED_FROM := 18 * 60  # you can't sleep before this in the day
const HEAL := 2  # each part that isn't crippled heals this much in a night
const WORK_REACH := 6  # someone works only a building within this many steps of their bed
const WORK_FROM := 8 * 60
const HOME_FROM := 18 * 60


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


# --- who lives and works here --------------------------------------------------------------

## The shelter `who` lives in here, or null.
static func home_of(zone: Zone, who: String) -> Entity:
	for e in Buildings.owned_by(zone, zone.hero_id):
		if (e.get_part("Building") as Building).residents.has(who):
			return e
	return null


## The building `who` works here, or null.
static func work_of(zone: Zone, who: String) -> Entity:
	for e in Buildings.owned_by(zone, zone.hero_id):
		if (e.get_part("Building") as Building).worker == who:
			return e
	return null


## A shelter of yours here with a bed free, or null.
static func free_shelter(zone: Zone) -> Entity:
	for e in Buildings.owned_by(zone, zone.hero_id):
		if beds_free(zone, e) > 0:
			return e
	return null


## Talk choices about the hub for someone at a hub you claimed: {id, text, enabled, why}.
static func choices(w: World, npc: Entity) -> Array:
	var z := w.active
	var out: Array = []
	if Buildings.heart_of(z, z.hero_id) == Zone.NO_LURE:
		return out
	var brain := npc.get_part("Brain") as Brain
	var home := home_of(z, npc.id)
	if home == null and brain != null and brain.leader() == z.hero_id:
		var shelter := free_shelter(z)
		out.append({"id": "hub_live", "text": "Live here: take a bed in the shelter.", "enabled": shelter != null,
			"why": "" if shelter != null else "There is no free bed in a shelter here. Build one, or make room."})
	if home == null:
		return out
	var working := work_of(z, npc.id)
	for e in Buildings.owned_by(z, z.hero_id):
		var def := Buildings.def_of(z, e)
		if def == null or def.job.is_empty() or e == working:
			continue
		var b := e.get_part("Building") as Building
		var steps := TileGrid.distance(home.pos, e.pos)
		var why := ""
		if b.worker != "":
			why = "%s works it already." % z.name_of(b.worker)
		elif steps > WORK_REACH:
			why = "It is %d steps from their bed; people work only within %d." % [steps, WORK_REACH]
		out.append({"id": "hub_work:" + e.id, "text": "Work the %s." % def.display_name.to_lower(), "enabled": why == "", "why": why})
	if working != null:
		out.append({"id": "hub_stop_work", "text": "Stop working the %s." % Buildings.def_of(z, working).display_name.to_lower(), "enabled": true, "why": ""})
	return out


## Does a hub talk choice. Returns true if it was one.
static func choose(w: World, npc: Entity, choice_id: String) -> bool:
	var z := w.active
	if choice_id == "hub_live":
		var shelter := free_shelter(z)
		if shelter == null:
			return true
		(npc.get_part("Brain") as Brain).clear_goals()
		(shelter.get_part("Building") as Building).residents.append(npc.id)
		_write_day(z, npc)
		z.deeds.record("moved_in", z.turn(), {"actor": z.hero_id, "target": npc.id, "building": shelter.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
		z.plan_all()
		return true
	if choice_id.begins_with("hub_work:"):
		var target: Entity = z.entities.get(choice_id.trim_prefix("hub_work:"))
		if target == null:
			return true
		_stop_work(z, npc.id)
		(target.get_part("Building") as Building).worker = npc.id
		_write_day(z, npc)
		z.plan_all()
		return true
	if choice_id == "hub_stop_work":
		_stop_work(z, npc.id)
		_write_day(z, npc)
		z.plan_all()
		return true
	return false


## Someone leaves the hub (follows you away, or dies): their bed and their job are freed.
static func move_out(zone: Zone, who: String) -> void:
	_stop_work(zone, who)
	var home := home_of(zone, who)
	if home != null:
		var b := home.get_part("Building") as Building
		b.residents.remove_at(b.residents.find(who))


static func _stop_work(zone: Zone, who: String) -> void:
	var working := work_of(zone, who)
	if working != null:
		(working.get_part("Building") as Building).worker = ""


## Writes the day of someone who lives here: home by the shelter at night, at their work (or
## about the hub) from 08:00, home again from 18:00.
static func _write_day(zone: Zone, npc: Entity) -> void:
	var home := home_of(zone, npc.id)
	if home == null:
		return
	var schedule := npc.get_part("Schedule") as Schedule
	if schedule == null:
		schedule = npc.add_part(PartRegistry.create("Schedule")) as Schedule
	schedule.home = _tile_beside(zone, home, npc)
	var day_at := schedule.home
	var doing := "about the hub"
	var working := work_of(zone, npc.id)
	if working != null:
		day_at = _tile_beside(zone, working, npc)
		doing = "working the %s" % Buildings.def_of(zone, working).display_name.to_lower()
	schedule.entries = [
		{"from": 0, "at": schedule.home, "activity": "sleeping"},
		{"from": WORK_FROM, "at": day_at, "activity": doing},
		{"from": HOME_FROM, "at": schedule.home, "activity": "resting"},
	]


## The first open tile beside a building, in a fixed order (south, east, west, north, then the
## corners), or the building's own tile if none is open.
static func _tile_beside(zone: Zone, e: Entity, who: Entity) -> Vector2i:
	for d: Vector2i in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var p := e.pos + d
		if zone.grid.in_bounds(p) and not zone.grid.blocks_move(p) and (zone.blocker(p) == "" or zone.blocker(p) == who.id) and Buildings.at(zone, p) == null:
			return p
	return e.pos
