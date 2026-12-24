class_name HistoryWriter
extends RefCounted
## Writes each simulated event twice, the way Caves of Qud gives every sultan event a gospel and a
## tomb inscription (Grinblat and Bucklew 2017): a plain chronicle, and a carving in the voice of
## the side that came out well, which praises it and leaves out what went badly. Templates are
## content (content/history/texts), keyed by the event type, or "type:outcome" when the outcome
## changes the story. A cause is told through the cause event's own short "gist".

## The slots each text key may use; content validation checks every template against this.
const BASE := ["year"]
const SLOTS := {
	"founding": ["a", "a_meaning", "site", "site_meaning", "terrain", "in_terrain", "who"],
	"founding:first": ["a", "a_meaning", "site", "site_meaning", "terrain", "in_terrain", "who"],
	"death:old": ["a", "who", "who_role"],
	"death:fell": ["a", "who", "who_role"],
	"succession:heir": ["a", "who", "whom"],
	"succession:chosen": ["a", "who", "whom"],
	"usurpation": ["a", "who", "whom"],
	"hard_years": ["a", "site", "nature"],
	"abandonment": ["a", "site", "site_meaning"],
	"trade": ["a", "b", "site", "site2"],
	"dispute": ["a", "b", "site", "site_meaning"],
	"raid": ["a", "b", "site", "who"],
	"raid:loot": ["a", "b", "site", "who", "thing", "thing_meaning"],
	"battle:held": ["a", "b", "site"],
	"conquest": ["a", "b", "site", "site_meaning"],
	"peace": ["a", "b"],
	"marriage": ["a", "b", "who", "whom"],
	"gift": ["a", "b", "who", "whom", "thing", "thing_meaning"],
	"shrine": ["a", "site", "who", "nature"],
	"craft": ["a", "site", "who", "thing", "thing_meaning", "material", "kind", "a_kind"],
	"craft:for": ["a", "site", "who", "whom", "thing", "thing_meaning", "material", "kind", "a_kind"],
	"loss:fell": ["a", "who", "thing", "thing_meaning", "site"],
	"loss:buried": ["a", "who", "thing", "thing_meaning"],
	"taken": ["a", "b", "who", "thing", "thing_meaning", "site"],
	"integration": ["peoples"],
}


static func key_of(e: Dictionary) -> String:
	var with := str(e["type"]) + ":" + str(e["outcome"])
	return with if SLOTS.has(with) else str(e["type"])


static func write(h: History, db: ContentDB, rng: RandomNumberGenerator) -> void:
	for e: Dictionary in h.events:
		var def: HistoryTextDef = db.history_texts.get(key_of(e))
		if def == null:
			continue
		var ctx := context(h, db, e)
		if str(e["cause"]) != "":
			var cause := h.event(str(e["cause"]))
			var cause_def: HistoryTextDef = db.history_texts.get(key_of(cause))
			if cause_def != null and not cause_def.gist.is_empty():
				ctx["cause"] = HistoryGrammar.expand(_one(cause_def.gist, rng), context(h, db, cause), rng)
		e["chronicle"] = _sentence(def.chronicle_caused if ctx.has("cause") and not def.chronicle_caused.is_empty() else def.chronicle, ctx, rng)
		e["carving"] = _sentence(def.carving, ctx, rng)


static func _one(list: PackedStringArray, rng: RandomNumberGenerator) -> String:
	return list[RngStreams.range_in(rng, 0, list.size() - 1)]


static func _sentence(list: PackedStringArray, ctx: Dictionary, rng: RandomNumberGenerator) -> String:
	return HistoryGrammar.expand(_one(list, rng), ctx, rng) if not list.is_empty() else ""


## What an event's text can say: names of its peoples, sites, figures and artifact.
static func context(h: History, db: ContentDB, e: Dictionary) -> Dictionary:
	var ctx := {"year": str(e["year"])}
	var peoples: Array = e["peoples"]
	if peoples.size() > 0:
		ctx["a"] = str(h.peoples[peoples[0]]["name"])
		ctx["a_meaning"] = str(h.peoples[peoples[0]]["meaning"])
	if peoples.size() > 1:
		ctx["b"] = str(h.peoples[peoples[1]]["name"])
	var names := PackedStringArray()
	for pid: String in peoples:
		names.append("the " + str(h.peoples[pid]["name"]))
	ctx["peoples"] = ", ".join(names.slice(0, names.size() - 1)) + " and " + names[-1] if names.size() > 1 else (names[0] if names.size() == 1 else "")
	var sites: Array = e["sites"]
	if sites.size() > 0 and h.sites.has(str(sites[0])):
		var s: Dictionary = h.sites[sites[0]]
		ctx["site"] = str(s["name"])
		ctx["site_meaning"] = str(s["meaning"])
		var words: Dictionary = db.history.terrain_words.get(str(s["terrain"]), {})
		ctx["terrain"] = str(words.get("the", s["terrain"]))
		ctx["in_terrain"] = str(words.get("in", s["terrain"]))
	if sites.size() > 1 and h.sites.has(str(sites[1])):
		ctx["site2"] = str(h.sites[sites[1]]["name"])
	var figs: Array = e["figures"]
	if figs.size() > 0:
		ctx["who"] = h.full_name(str(figs[0]))
		var role := str(h.figures[figs[0]]["role"])
		ctx["who_role"] = str(db.history.roles.get(role, {}).get("gloss", role))
	if figs.size() > 1:
		ctx["whom"] = h.full_name(str(figs[1]))
	var aid := str(e["artifact"])
	if aid != "":
		var a: Dictionary = h.artifacts[aid]
		ctx["thing"] = str(a["name"])
		ctx["thing_meaning"] = str(a["meaning"])
		ctx["material"] = str(a["material"])
		var kind := str(db.history.artifacts[a["kind"]]["gloss"])
		ctx["kind"] = kind
		ctx["a_kind"] = ("an " if "aeiou".contains(kind[0]) else "a ") + kind
	if str(e["type"]) in ["hard_years", "shrine"]:
		ctx["nature"] = str(e["outcome"])
	return ctx


## Template problems in one text definition, for ContentDB.
static func validate(def: HistoryTextDef) -> PackedStringArray:
	var out := PackedStringArray()
	if not SLOTS.has(def.key):
		out.append("history text %s: no such event" % def.key)
		return out
	if def.chronicle.is_empty() or def.carving.is_empty():
		out.append("history text %s: needs a chronicle and a carving" % def.key)
	var allowed: Array = BASE + SLOTS[def.key]
	var with_cause: Array = allowed + ["cause"]
	for t in def.chronicle + def.carving + def.gist:
		for slot in HistoryGrammar.slots(t):
			if not allowed.has(slot):
				out.append("history text %s: unknown slot %s" % [def.key, slot])
	for t in def.chronicle_caused:
		for slot in HistoryGrammar.slots(t):
			if not with_cause.has(slot):
				out.append("history text %s: unknown slot %s" % [def.key, slot])
	return out
