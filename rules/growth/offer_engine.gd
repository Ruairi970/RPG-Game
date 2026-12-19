class_name OfferEngine
extends RefCounted
## Builds an evolution offer from a frozen evidence snapshot.
##
## Order of work: eligibility (requirements, exclusions, ownership) is checked
## before ranking. Ranking: tier first, so a rare hybrid is never crowded out,
## then weight x evidence, then a draw from the dedicated "offer" stream for ties.
## Universal fallbacks fill the remaining places so there is always a pivot.

const MAX_CHOICES := 3

var content: ContentDB


func _init(db: ContentDB) -> void:
	content = db


## Returns an offer dictionary:
## {id, milestone, choices: [{evolution_id, display_name, explanation, cost, reasons}],
##  can_defer: true, debug: {id: "eligible" | "rejected: why" | "displaced"}}
func build_offer(hero_id: String, milestone: int, evidence: Dictionary, owned: PackedStringArray, rng: RandomNumberGenerator) -> Dictionary:
	var debug := {}
	var earned: Array[Dictionary] = []
	var fallbacks: Array[Dictionary] = []
	for evo_id in content.sorted_ids():
		var def: EvolutionDef = content.evolutions[evo_id]
		var rejection := _rejection(def, evidence, owned)
		if rejection != "":
			debug[evo_id] = "rejected: %s" % rejection
			continue
		debug[evo_id] = "eligible"
		var candidate := {
			"def": def,
			"score": def.weight * maxi(1, _evidence_total(def, evidence)),
			"tiebreak": rng.randi(),
			"reasons": _reasons(def, evidence),
		}
		if def.tier == EvolutionDef.TIER_UNIVERSAL:
			fallbacks.append(candidate)
		else:
			earned.append(candidate)
	earned.sort_custom(_ranks_before)
	fallbacks.sort_custom(_ranks_before)

	var picked: Array[Dictionary] = []
	for candidate in earned:
		if picked.size() < MAX_CHOICES:
			picked.append(candidate)
		else:
			debug[(candidate["def"] as EvolutionDef).id] = "displaced"
	# Keep one place for a pivot whenever the earned list would fill the offer
	# and a fallback exists, unless a hybrid needs all three places.
	var want_pivot := not fallbacks.is_empty() and picked.size() == MAX_CHOICES and not _has_hybrid(picked)
	if want_pivot:
		var dropped: Dictionary = picked.pop_back()
		debug[(dropped["def"] as EvolutionDef).id] = "displaced"
	for candidate in fallbacks:
		if picked.size() < MAX_CHOICES:
			picked.append(candidate)
		else:
			debug[(candidate["def"] as EvolutionDef).id] = "displaced"

	var choices: Array = []
	for candidate in picked:
		var def: EvolutionDef = candidate["def"]
		choices.append({
			"evolution_id": def.id,
			"display_name": def.display_name,
			"explanation": def.explanation,
			"cost": def.cost,
			"reasons": candidate["reasons"],
		})
	return {
		"id": "offer:%s:%d" % [hero_id, milestone],
		"milestone": milestone,
		"choices": choices,
		"can_defer": true,
		"debug": debug,
	}


func _rejection(def: EvolutionDef, evidence: Dictionary, owned: PackedStringArray) -> String:
	if owned.has(def.id):
		return "already owned"
	for other in def.excludes:
		if owned.has(other):
			return "excluded by %s" % other
	for owned_id in owned:
		var owned_def: EvolutionDef = content.evolutions.get(owned_id)
		if owned_def != null and owned_def.excludes.has(def.id):
			return "excluded by %s" % owned_id
	for key in def.requires_all:
		if int(evidence.get(key, {}).get("total", 0)) < def.min_evidence:
			return "missing evidence %s" % key
	if def.requires_same_encounter and not def.requires_all.is_empty():
		var shared: Array = (evidence[def.requires_all[0]]["encounters"] as Array).duplicate()
		for key in def.requires_all:
			var here: Array = evidence[key]["encounters"]
			shared = shared.filter(func(e: Variant) -> bool: return here.has(e))
		if shared.is_empty():
			return "requirements never met in the same encounter"
	return ""


func _evidence_total(def: EvolutionDef, evidence: Dictionary) -> int:
	var sum := 0
	for key in def.requires_all:
		sum += int(evidence.get(key, {}).get("total", 0))
	return sum


func _reasons(def: EvolutionDef, evidence: Dictionary) -> Array:
	var out: Array = []
	for key in def.requires_all:
		for deed_id: String in evidence.get(key, {}).get("deeds", []):
			out.append(deed_id)
	return out


func _has_hybrid(candidates: Array[Dictionary]) -> bool:
	for candidate in candidates:
		if (candidate["def"] as EvolutionDef).tier == EvolutionDef.TIER_HYBRID:
			return true
	return false


static func _ranks_before(a: Dictionary, b: Dictionary) -> bool:
	var da: EvolutionDef = a["def"]
	var db_def: EvolutionDef = b["def"]
	if da.tier != db_def.tier:
		return da.tier > db_def.tier
	if a["score"] != b["score"]:
		return a["score"] > b["score"]
	if a["tiebreak"] != b["tiebreak"]:
		return a["tiebreak"] > b["tiebreak"]
	return da.id < db_def.id
