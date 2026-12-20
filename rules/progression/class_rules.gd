class_name ClassRules
extends RefCounted
## Pure eligibility checks over the journal. The class screen explains a locked
## class with the same check the gate uses.


## {"eligible", "progress": [{label, have, need}], "because": [journal entry texts]}
static func check(def: ClassDef, journal: Journal) -> Dictionary:
	var progress: Array = []
	var because: PackedStringArray = []
	var eligible := true
	if def.baseline:
		return {"eligible": true, "progress": progress, "because": PackedStringArray(["Always offered to your archetype."])}
	for req in def.requirements:
		var bits := req.split("|")
		var kind := bits[0]
		var need := int(bits[1])
		var field := bits[2] if bits.size() > 2 else ""
		var after := bits[3] if bits.size() > 3 else ""
		var label := bits[4] if bits.size() > 4 else kind
		var matched := _matching(journal, kind, after)
		var have := matched.size()
		if field != "":
			var seen := {}
			for entry: Dictionary in matched:
				seen[str(entry.get(field, ""))] = true
			have = seen.size()
		progress.append({"label": label, "have": mini(have, need), "need": need})
		if have < need:
			eligible = false
		else:
			for entry: Dictionary in matched:
				if str(entry["text"]) != "" and not because.has(entry["text"]):
					because.append(entry["text"])
	return {"eligible": eligible, "progress": progress, "because": because}


static func _matching(journal: Journal, kind: String, after: String) -> Array:
	var out: Array = []
	var start := 0
	if after != "":
		start = -1
		for i in journal.entries.size():
			if journal.entries[i]["kind"] == after and journal.entries[i]["phase"] != Journal.PHASE_CLASSED:
				start = i + 1
				break
		if start < 0:
			return out
	for i in range(start, journal.entries.size()):
		var entry: Dictionary = journal.entries[i]
		if entry["kind"] == kind and entry["phase"] != Journal.PHASE_CLASSED:
			out.append(entry)
	return out
