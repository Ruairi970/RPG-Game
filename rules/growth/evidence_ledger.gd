class_name EvidenceLedger
extends RefCounted
## Evidence derived from deeds. Keys look like "lured_strike:bell".
##
## Anti-farming rules:
## - only deeds credited to the player count;
## - practice encounters never count;
## - each (key, target) counts once per encounter, so repeating a trick does nothing;
## - a deed id is never counted twice, even if the same log is fed in again.

var _entries: Dictionary = {}  # key -> {"total": int, "encounters": Array[String], "deeds": Array[String]}
var _seen_deeds: Dictionary = {}  # deed id -> true
var _seen_pairs: Dictionary = {}  # "encounter|key|target" -> true


static func key_for(deed: Dictionary) -> String:
	if str(deed["target_kind"]) == "":
		return str(deed["type"])
	return "%s:%s" % [deed["type"], deed["target_kind"]]


## Feeds an encounter's deeds into the ledger. Resonance amplifies evidence.
func absorb(deed_log: DeedLog, practice: bool, resonance: int) -> void:
	if practice:
		return
	var value := 1 + resonance / 5
	for deed in deed_log.entries:
		var deed_id := str(deed["id"])
		if _seen_deeds.has(deed_id):
			continue
		_seen_deeds[deed_id] = true
		if deed["credit"] != DeedLog.CREDIT_PLAYER:
			continue
		var key := key_for(deed)
		var pair := "%s|%s|%s" % [deed["encounter"], key, deed["target"]]
		if _seen_pairs.has(pair):
			continue
		_seen_pairs[pair] = true
		if not _entries.has(key):
			_entries[key] = {"total": 0, "encounters": [], "deeds": []}
		var entry: Dictionary = _entries[key]
		entry["total"] = int(entry["total"]) + value
		if not (entry["encounters"] as Array).has(deed["encounter"]):
			(entry["encounters"] as Array).append(deed["encounter"])
		(entry["deeds"] as Array).append(deed_id)


func total(key: String) -> int:
	return int(_entries.get(key, {}).get("total", 0))


## A frozen copy used for one offer, so later play cannot change that offer.
func snapshot() -> Dictionary:
	return _entries.duplicate(true)


func to_dict() -> Dictionary:
	return {"entries": _entries.duplicate(true), "seen_deeds": _seen_deeds.keys(), "seen_pairs": _seen_pairs.keys()}


static func from_dict(data: Dictionary) -> EvidenceLedger:
	var ledger := EvidenceLedger.new()
	ledger._entries = (data.get("entries", {}) as Dictionary).duplicate(true)
	for deed_id: String in data.get("seen_deeds", []):
		ledger._seen_deeds[deed_id] = true
	for pair: String in data.get("seen_pairs", []):
		ledger._seen_pairs[pair] = true
	return ledger
