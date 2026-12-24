class_name Lore
extends RefCounted
## How the generated history reaches the player (docs/superpowers/specs/2026-12-24-histories-design.md),
## the way Caves of Qud scatters sultan gospels on engravings, relics and the water ritual:
## - examining a thing with a Secret tells its note; with a HistoryMark, the next untold carving of
##   its people; with a Relic, the chronicle of the artifact's making;
## - dress() turns a RelicCache into the history's relic, hidden where the cache was;
## - the salt rite tells the next untold chronicle (Rite).
## Every fragment is a secret ("history:<event>:carving" or ":chronicle"): 25 XP the first time,
## shareable in the rite. Rules here name no place, person or event: all comes from the history.

const PREFIX := "history:"


## Examines `thing` for the hero entity `h`.
static func examine(zone: Zone, h: Entity, thing: Entity) -> void:
	var hero := zone.hero_data
	if hero == null:
		return
	var secret := thing.get_part("Secret") as Secret
	if secret != null and hero.note("secret", thing.id, {"target": thing.id, "site": zone.id, "text": secret.note}):
		hero.gain_xp(Secret.XP, zone.db)
		zone.deeds.record("secret_found", zone.turn(), {"actor": h.id, "target": thing.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	if zone.history == null:
		return
	var mark := thing.get_part("HistoryMark") as HistoryMark
	if mark != null and mark.event != "":
		# Read before: the same words again, and nothing more to learn.
		var known := zone.history.event(mark.event)
		zone.deeds.record("carving_again", zone.turn(), {"actor": h.id, "target": thing.id, "text": fragment(zone.history, known, "carving", people_of(zone.history, thing)) if not known.is_empty() else "", "credit": DeedLog.CREDIT_PLAYER})
	elif mark != null:
		var e := next_carving(zone, thing)
		if e.is_empty():
			var people := people_of(zone.history, thing)
			zone.deeds.record("carving_known", zone.turn(), {"actor": h.id, "target": thing.id, "people": str(zone.history.peoples.get(people, {}).get("name", "")), "credit": DeedLog.CREDIT_PLAYER})
		else:
			var sid := secret_id(e, "carving")
			mark.event = str(e["id"])
			Rite.learn_secret(zone, hero, sid, fragment(zone.history, e, "carving", people_of(zone.history, thing)), thing.id)
			zone.deeds.record("carving_read", zone.turn(), {"actor": h.id, "target": thing.id, "event": str(e["id"]), "told": [sid], "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	read_relic(zone, h, thing)


## Learns what a relic's story holds that the hero doesn't know yet: on examining it, and on
## picking it up (zone.gd), so nobody carries one without knowing what it is.
static func read_relic(zone: Zone, h: Entity, thing: Entity) -> void:
	var relic := thing.get_part("Relic") as Relic
	if relic == null or zone.history == null or zone.hero_data == null or not zone.history.artifacts.has(relic.artifact):
		return
	var told: Array = []
	for e: Dictionary in artifact_events(zone.history, relic.artifact):
		var sid := secret_id(e, "chronicle")
		if not zone.hero_data.secrets.has(sid):
			Rite.learn_secret(zone, zone.hero_data, sid, fragment(zone.history, e, "chronicle"), thing.id)
			told.append(sid)
	if not told.is_empty():
		zone.deeds.record("relic_read", zone.turn(), {"actor": h.id, "target": thing.id, "told": told, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})


## What the journal shows: the history fragments the hero knows, oldest first (a carving before a
## chronicle of the same event), then other secrets in the order learned. [{year, text}]
static func journal(history: History, hero: Hero) -> Array:
	var old: Array = []
	var other: Array = []
	for sid: String in hero.secrets:
		var text := str(hero.secrets[sid].get("text", ""))
		if sid.begins_with(PREFIX) and history != null:
			var bits := sid.trim_prefix(PREFIX).split(":")
			var e := history.event(bits[0])
			if not e.is_empty():
				old.append({"year": int(e["year"]), "order": history.events.find(e) * 2 + (0 if bits[1] == "carving" else 1), "text": text})
				continue
		other.append({"year": 0, "order": 0, "text": text})
	old.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["order"]) < int(b["order"]))
	return old + other


static func secret_id(e: Dictionary, kind: String) -> String:
	return "%s%s:%s" % [PREFIX, e["id"], kind]


## The people a carving speaks for.
static func people_of(history: History, thing: Entity) -> String:
	var ids := history.people_ids()
	var mark := thing.get_part("HistoryMark") as HistoryMark
	return ids[mark.slot % ids.size()] if mark != null and not ids.is_empty() else ""


## The carving an unread stone will tell: its people's most notable event that neither the hero
## knows nor another stone already holds, or {} when none is left (review focus 3 and 4).
static func next_carving(zone: Zone, thing: Entity) -> Dictionary:
	var people := people_of(zone.history, thing)
	for e: Dictionary in zone.history.carvings_of(people):
		if not zone.hero_data.secrets.has(secret_id(e, "carving")):
			return e
	return {}


## Whether reading `thing` would teach the hero something.
static func untold(zone: Zone, thing: Entity) -> bool:
	if zone.history == null or zone.hero_data == null:
		return false
	var mark := thing.get_part("HistoryMark") as HistoryMark
	return mark != null and mark.event == "" and not next_carving(zone, thing).is_empty()


## The next chronicle someone who knows old stories can tell: the most notable event of all whose
## chronicle the hero lacks, or {}.
static func next_chronicle(history: History, hero: Hero) -> Dictionary:
	if history == null:
		return {}
	for e: Dictionary in history.notable():
		if not hero.secrets.has(secret_id(e, "chronicle")):
			return e
	return {}


## The making of an artifact, then whatever else happened to it, in order.
static func artifact_events(history: History, aid: String) -> Array:
	var out: Array = []
	for e: Dictionary in history.events:
		if str(e["artifact"]) == aid:
			out.append(e)
	return out


## A fragment as the journal and the log show it: who tells it, the year, the words. A carving is
## in its people's voice (`by`, or the event's own voice).
static func fragment(history: History, e: Dictionary, kind: String, by := "") -> String:
	if kind == "carving":
		var voice := by if by != "" else history.voice_of(e)
		var name := str(history.peoples[voice]["name"]) if history.peoples.has(voice) else ""
		return "Carved by the %s (year %d of the old count): %s" % [name, int(e["year"]), str(e["carving"])]
	return "Year %d of the old count: %s" % [int(e["year"]), str(e["chronicle"])]


## Turns each RelicCache in the zone into the history's relic: the artifact kind's blueprint, its
## generated name and story, the kind's mods, hidden as the cache was. Does nothing twice.
static func dress(zone: Zone) -> void:
	if zone.history == null:
		return
	var aid := zone.history.relic()
	if aid == "":
		return
	var caches := PackedStringArray()
	for eid: String in zone.entities:
		if (zone.entities[eid] as Entity).has_part("RelicCache"):
			caches.append(eid)
	caches.sort()
	for eid in caches:
		var cache: Entity = zone.entities[eid]
		var at := cache.pos
		var difficulty := (cache.get_part("RelicCache") as RelicCache).difficulty
		zone.remove_entity(eid)
		var a: Dictionary = zone.history.artifacts[aid]
		var kind: Dictionary = zone.db.history.artifacts[a["kind"]]
		var item := zone.db.blueprints.spawn(str(kind["blueprint"]), eid)
		var maker := zone.history.full_name(str(a["maker"]))
		var people := str(zone.history.peoples[a["people"]]["name"]) if zone.history.peoples.has(str(a["people"])) else ""
		(item.get_part("Render") as Render).name = str(a["name"])
		(item.get_part("Description") as Description).text = "%s (%s), %s of %s made by %s of the %s, in a world that met ours at the Integration. Examine it to learn its story." % [a["name"], a["meaning"], kind["gloss"], a["material"], maker, people]
		for mod: String in kind.get("mods", []):
			Crafting.apply_mod(zone, item, mod)
		var relic := PartRegistry.create("Relic") as Relic
		relic.artifact = aid
		item.add_part(relic)
		Zone.hide_thing(item, difficulty)
		zone.add(item, at)
