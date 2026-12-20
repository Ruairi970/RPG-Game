class_name Journal
extends RefCounted
## My Path: a chronological record of what the survivor actually did. Class,
## feat and affinity checks read only this. Each event is recorded once, by key,
## so retries, reloads and repeated clicks never add credit.

const PHASE_BEFORE_AWAKENING := "before_awakening"
const PHASE_AWAKENED := "awakened"
const PHASE_CLASSED := "classed"

var entries: Array = []  # each: {id, kind, key, site, turn, level, actor, target, source, phase, text, ...}
var _keys: Dictionary = {}


## Records an event unless one with the same key exists. Returns true if new.
func record(kind: String, key: String, data: Dictionary) -> bool:
	var full_key := "%s|%s" % [kind, key]
	if _keys.has(full_key):
		return false
	var entry := data.duplicate()
	entry["id"] = "path_%d" % (entries.size() + 1)
	entry["kind"] = kind
	entry["key"] = full_key
	for field in ["site", "actor", "target", "source", "phase", "text"]:
		if not entry.has(field):
			entry[field] = ""
	for field in ["turn", "level"]:
		if not entry.has(field):
			entry[field] = 0
	entries.append(entry)
	_keys[full_key] = true
	return true


func of_kind(kind: String, phase: String = "") -> Array:
	var out: Array = []
	for entry: Dictionary in entries:
		if entry["kind"] == kind and (phase == "" or entry["phase"] == phase):
			out.append(entry)
	return out


## How many different values of `field` appear in events of this kind before class choice.
func distinct(kind: String, field: String) -> int:
	var seen := {}
	for entry: Dictionary in entries:
		if entry["kind"] == kind and entry["phase"] != PHASE_CLASSED:
			seen[str(entry.get(field, ""))] = true
	return seen.size()


func to_dict() -> Dictionary:
	return {"entries": entries.duplicate(true)}


static func from_dict(data: Dictionary) -> Journal:
	var j := Journal.new()
	for entry: Dictionary in data.get("entries", []):
		j.entries.append(JsonUtil.decode(entry.duplicate()))  # JSON numbers come back as floats
		j._keys[str(entry["key"])] = true
	return j
