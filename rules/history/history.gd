class_name History
extends RefCounted
## A generated past (docs/superpowers/specs/2026-12-24-histories-design.md): the peoples, sites,
## notable figures and artifacts of the realm the System laid over Earth, and the events between
## them up to the Integration. Made once per game from the "history" stream (HistorySim writes the
## events, HistoryWriter their texts) and saved whole in the world file, so a content edit never
## rewrites a game in progress.

var seed_value := 0
var peoples: Dictionary = {}  # id -> {name, meaning, temperament, terrain}
var sites: Dictionary = {}  # id -> {name, meaning, kind, terrain, people, pop, shrine, ruin, founded, next}
var figures: Dictionary = {}  # id -> {name, epithet, people, role, born, died, parent, spouse, lifespan}
var artifacts: Dictionary = {}  # id -> {name, meaning, kind, material, maker, made, holder, people, lost, site}
var events: Array = []  # {id, year, type, peoples, sites, figures, artifact, cause, outcome, weight, chronicle, carving}


## Writes the history for `seed_value` from the content in `db`.
static func generate(db: ContentDB, seed_value: int) -> History:
	var streams := RngStreams.new(seed_value)
	return generate_from(db, streams.stream("history"), seed_value)


static func generate_from(db: ContentDB, rng: RandomNumberGenerator, seed_value: int) -> History:
	var h := HistorySim.run(db.history, rng)
	h.seed_value = seed_value
	HistoryWriter.write(h, db, rng)
	return h


func event(id: String) -> Dictionary:
	for e: Dictionary in events:
		if str(e["id"]) == id:
			return e
	return {}


## A figure's name with the epithet they earned ("Doru the Founder").
func full_name(fid: String) -> String:
	var f: Dictionary = figures.get(fid, {})
	if f.is_empty():
		return ""
	return str(f["name"]) + (" " + str(f["epithet"]) if str(f["epithet"]) != "" else "")


## The artifact that came through into our world as a relic: the one with the most told about
## it, the lost ones first; "" when history made none.
func relic() -> String:
	var best := ""
	var best_score := -1
	var ids := artifacts.keys()
	ids.sort()
	for aid: String in ids:
		var score := 0
		for e: Dictionary in events:
			if str(e["artifact"]) == aid:
				score += 1
		if bool(artifacts[aid]["lost"]):
			score += 100
		if score > best_score:
			best = aid
			best_score = score
	return best


## The events worth carving or telling, most important first (ties by year): what carvings and
## the salt rite reveal. `people` limits it to events that people took part in.
func notable(people := "") -> Array:
	var out: Array = []
	for e: Dictionary in events:
		if int(e["weight"]) < HistorySim.NOTABLE:
			continue
		if people != "" and not (e["peoples"] as Array).has(people):
			continue
		out.append(e)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["weight"]) != int(b["weight"]):
			return int(a["weight"]) > int(b["weight"])
		return int(a["year"]) < int(b["year"]))
	return out


## Whose voice an event's carving is in: the side that came out well. A held battle is the
## defenders' (named second); the end of the old world is anyone's (""); otherwise the first named.
func voice_of(e: Dictionary) -> String:
	var peoples: Array = e["peoples"]
	if str(e["type"]) == "integration" or peoples.is_empty():
		return ""
	if str(e["type"]) == "battle" and peoples.size() > 1:
		return str(peoples[1])
	return str(peoples[0])


## The events a people would carve: their own boasts and the end of the old world, most important
## first.
func carvings_of(people: String) -> Array:
	return notable().filter(func(e: Dictionary) -> bool: return voice_of(e) == people or voice_of(e) == "")


func people_ids() -> PackedStringArray:
	var ids := PackedStringArray(peoples.keys())
	ids.sort()
	return ids


func to_dict() -> Dictionary:
	return {"seed": seed_value, "peoples": peoples.duplicate(true), "sites": sites.duplicate(true), "figures": figures.duplicate(true), "artifacts": artifacts.duplicate(true), "events": events.duplicate(true)}


static func from_dict(d: Dictionary) -> History:
	var h := History.new()
	h.seed_value = int(d.get("seed", 0))
	h.peoples = JsonUtil.decode(d.get("peoples", {}))
	h.sites = JsonUtil.decode(d.get("sites", {}))
	h.figures = JsonUtil.decode(d.get("figures", {}))
	h.artifacts = JsonUtil.decode(d.get("artifacts", {}))
	h.events = JsonUtil.decode(d.get("events", []))
	return h
