class_name DeedLog
extends RefCounted
## Facts the simulation resolved, with stable ids. Growth is derived from these,
## never from raw input, so idle input and UI cannot produce evidence.

const CREDIT_PLAYER := "player"
const CREDIT_NONE := "none"

var encounter_id: String
var entries: Array[Dictionary] = []


func _init(for_encounter: String = "") -> void:
	encounter_id = for_encounter


## Records a deed. `fields` should hold actor, target, target_kind, credit and intent.
func record(type: String, turn: int, fields: Dictionary) -> Dictionary:
	var entry := {
		"id": "%s:%d" % [encounter_id, entries.size()],
		"type": type,
		"encounter": encounter_id,
		"turn": turn,
		"actor": "",
		"target": "",
		"target_kind": "",
		"credit": CREDIT_NONE,
		"intent": "accident",
	}
	entry.merge(fields, true)
	entries.append(entry)
	return entry


func of_type(type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in entries:
		if entry["type"] == type:
			out.append(entry)
	return out


func to_dict() -> Dictionary:
	return {"encounter_id": encounter_id, "entries": JsonUtil.encode(entries)}


static func from_dict(d: Dictionary) -> DeedLog:
	var log := DeedLog.new(str(d.get("encounter_id", "")))
	for entry: Dictionary in JsonUtil.decode(d.get("entries", [])):
		log.entries.append(entry)
	return log
