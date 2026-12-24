class_name Hub
extends RefCounted
## Life at a hub: who lives in its beds, who works its buildings, and each dawn's work. (Sleep is
## anywhere, as in Caves of Qud: see Rest. Healing is Qud's regeneration: see Healing.)

const WAKE := 6 * 60  # dawn: when each day's work is done
const WORK_REACH := 6  # someone works only a building within this many steps of their bed
const WORK_FROM := 8 * 60
const HOME_FROM := 18 * 60


## The tiles people sleep on in a building: its core and its pieces you can lie on, in order.
static func bed_tiles(zone: Zone, e: Entity) -> Array[Vector2i]:
	var out: Array[Vector2i] = [e.pos]
	for piece_id in (e.get_part("Building") as Building).pieces:
		var piece: Entity = zone.entities.get(piece_id)
		var phys := piece.get_part("Physics") as Physics if piece != null else null
		if piece != null and (phys == null or not phys.solid):
			out.append(piece.pos)
	return out


## Beds in a building, and how many no resident has taken.
static func beds_free(zone: Zone, e: Entity) -> int:
	var def := Buildings.def_of(zone, e)
	if def == null:
		return 0
	return def.beds - (e.get_part("Building") as Building).residents.size()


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
	out.append({"id": "hub_move_out", "text": "Move out of the shelter and go back to your own day.", "enabled": true, "why": ""})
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
	if choice_id == "hub_move_out":
		move_out(z, npc.id)
		z.deeds.record("moved_out", z.turn(), {"actor": z.hero_id, "target": npc.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
		z.plan_all()
		return true
	if choice_id == "hub_stop_work":
		_stop_work(z, npc.id)
		_write_day(z, npc)
		z.plan_all()
		return true
	return false


## Someone leaves the hub (follows you away, dies, or loses their shelter): their bed and their
## job are freed, and their own day comes back.
static func move_out(zone: Zone, who: String) -> void:
	_stop_work(zone, who)
	var home := home_of(zone, who)
	if home != null:
		var b := home.get_part("Building") as Building
		b.residents.remove_at(b.residents.find(who))
	var npc: Entity = zone.entities.get(who)
	var schedule := npc.get_part("Schedule") as Schedule if npc != null else null
	if schedule != null and not schedule.own_day.is_empty():
		schedule.home = schedule.own_day["home"]
		schedule.entries = (schedule.own_day["entries"] as Array).duplicate(true)
		schedule.own_day = {}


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
	if schedule.own_day.is_empty():
		schedule.own_day = {"home": schedule.home, "entries": schedule.entries.duplicate(true)}
	var b := home.get_part("Building") as Building
	var beds := bed_tiles(zone, home)
	schedule.home = beds[maxi(0, b.residents.find(npc.id)) % beds.size()]
	var day_at := schedule.home
	var doing := "doing odd jobs about the hub"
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
		if zone.grid.in_bounds(p) and not zone.grid.blocks_move(p) and (zone.blocker(p) == "" or zone.blocker(p) == who.id) and Buildings.piece_at(zone, p) == null:
			return p
	return e.pos


# --- each dawn's work -------------------------------------------------------------------------

## The worker of a building, if they are here and alive; else null.
static func _worker_here(zone: Zone, e: Entity) -> Entity:
	var who := (e.get_part("Building") as Building).worker
	var w: Entity = zone.entities.get(who)
	return w if w != null and zone.is_alive(w) and w.pos != Zone.CARRIED else null


## How many 06:00s fall after turn `from` and up to turn `to`.
static func dawns_between(from: int, to: int) -> int:
	return floori(float(to - WAKE) / Zone.TURNS_PER_DAY) - floori(float(from - WAKE) / Zone.TURNS_PER_DAY)


## Runs each dawn's work for the dawns between two turns: every worked building that makes
## something does so once a dawn, from your stockpiles, into the first of them.
static func dawn(zone: Zone, from: int, to: int) -> void:
	var dawns := dawns_between(from, to)
	if dawns <= 0:
		return
	for e in Buildings.every(zone):
		var def := Buildings.def_of(zone, e)
		if def == null:
			continue
		if bool(def.job.get("tends", false)):
			_tend(zone, e, def)
		elif str(def.job.get("makes", "")) != "":
			for i in dawns:
				if not _work_once(zone, e, def):
					break


## A worked infirmary at dawn: every crippled part of anyone within its reach mends to 1 point,
## without the scar it would keep healing alone (regeneration does the rest).
static func _tend(zone: Zone, e: Entity, def: BuildingDef) -> void:
	var b := e.get_part("Building") as Building
	if _worker_here(zone, e) == null:
		b.note = "Nobody works it."
		return
	b.note = ""
	var ids := PackedStringArray(zone.entities.keys())
	ids.sort()
	for eid in ids:
		var who: Entity = zone.entities[eid]
		var anatomy := who.get_part("Anatomy") as Anatomy
		if anatomy == null or who.pos == Zone.CARRIED or not zone.is_alive(who) or Buildings.distance_to(zone, e, who.pos) > def.heal_reach:
			continue
		for part: BodyPart in anatomy.body.parts.values():
			if part.is_crippled():
				Healing._mend(part, false)
				part.hp = 1
				zone.deeds.record("tended", zone.turn(), {"actor": b.worker, "target": who.id, "part": part.id, "credit": DeedLog.CREDIT_NONE})


static func _work_once(zone: Zone, e: Entity, def: BuildingDef) -> bool:
	var b := e.get_part("Building") as Building
	if _worker_here(zone, e) == null:
		b.note = "Nobody works it."
		return false
	var piles := Buildings.stockpiles(zone, b.owner)
	if piles.is_empty():
		b.note = "It needs a stockpile."
		return false
	var uses: Dictionary = def.job.get("uses", {})
	for bp_id: String in uses:
		var have := 0
		for pile in piles:
			have += Crafting.count(zone, pile, bp_id)
		if have < int(uses[bp_id]):
			b.note = "It needs %s in a stockpile." % _amounts(zone, uses)
			return false
	for bp_id: String in uses:
		var left := int(uses[bp_id])
		for pile in piles:
			var take := mini(left, Crafting.count(zone, pile, bp_id))
			if take > 0:
				Crafting.use_up(zone, pile, {bp_id: take})
				left -= take
	Crafting.give_made(zone, piles[0], {str(def.job["makes"]): int(def.job.get("count", 1))})
	b.note = ""
	zone.deeds.record("work_done", zone.turn(), {"actor": b.worker, "target": e.id, "makes": str(def.job["makes"]), "credit": DeedLog.CREDIT_NONE})
	return true


static func _amounts(zone: Zone, what: Dictionary) -> String:
	var bits := PackedStringArray()
	for bp_id: String in what:
		bits.append("%d %s" % [int(what[bp_id]), str(zone.db.blueprints.defs[bp_id].display_name).to_lower()])
	return " and ".join(bits)


## What a building's work is, in words for hover: who works it, what it makes each dawn, and why
## the last dawn made nothing.
static func work_words(zone: Zone, e: Entity) -> String:
	var def := Buildings.def_of(zone, e)
	if def == null or def.job.is_empty():
		return ""
	var b := e.get_part("Building") as Building
	var worker := _worker_here(zone, e)
	var out := PackedStringArray()
	if worker == null:
		out.append("Nobody works it. Ask someone who lives here to.")
	else:
		out.append("%s works it." % zone.name_of(worker.id))
	if def.job.has("makes"):
		var n := int(def.job.get("count", 1))
		var made := str(zone.db.blueprints.defs[str(def.job["makes"])].display_name).to_lower()
		out.append("Each dawn its worker makes %s from %s in a stockpile." % [("a " + made) if n == 1 else ("%d %ss" % [n, made]), _amounts(zone, def.job.get("uses", {}))])
	if bool(def.job.get("tends", false)):
		out.append("Each dawn its worker mends the crippled parts of anyone within %d steps, so they heal without a scar." % def.heal_reach)
	if b.note != "" and worker != null:
		out.append("Last dawn: " + b.note[0].to_lower() + b.note.substr(1))
	return " ".join(out)
