class_name Hero
extends RefCounted
## The persistent survivor: identity, earned history and any pending offer.

const BASE_ACTIONS: PackedStringArray = ["move", "strike", "throw_noise", "guard", "brace"]

var id: String
var display_name: String
var origin_id: String = ""
var body_id: String = ""
var bloodline_id: String = ""
var traits: PackedStringArray = []
var evolutions: PackedStringArray = []
var evidence := EvidenceLedger.new()
var milestone := 0
## The exact offer the player is looking at; saved so reloading cannot re-roll it.
var pending_offer: Dictionary = {}
var history: Array = []
## The hero's body persists between fights and expeditions, wounds included.
var body := Body.humanoid(8, 4, 4)

## Levels, Path of Dragons style: experience comes from what you do (deeds, fights,
## discoveries). Each level strengthens the body a little. Big upgrades (new skills)
## come only at milestone levels, when the System offers a Skill Selection shaped by
## your recorded deeds. Level 10 is reserved for the first evolution (M4).
const LEVEL_XP: PackedInt32Array = [0, 6, 14, 24, 36, 50, 66, 84, 104, 126]
const SKILL_MILESTONES: PackedInt32Array = [3, 6]
const EVOLUTION_LEVEL := 10
var xp := 0
var level := 1


func _init(hero_id: String = "hero", hero_name: String = "") -> void:
	id = hero_id
	display_name = hero_name


## Freezes the current evidence and builds the next offer. If an offer is already
## pending, that same offer is returned unchanged.
func open_offer(engine: OfferEngine, rng: RandomNumberGenerator) -> Dictionary:
	if not pending_offer.is_empty():
		return pending_offer
	milestone += 1
	pending_offer = engine.build_offer(id, milestone, evidence.snapshot(), evolutions, rng)
	return pending_offer


## Applies a choice exactly once. A repeated or stale confirm returns false and changes nothing.
func accept(offer_id: String, evolution_id: String) -> bool:
	if pending_offer.is_empty() or pending_offer["id"] != offer_id:
		return false
	var chosen: Dictionary = {}
	for choice: Dictionary in pending_offer["choices"]:
		if choice["evolution_id"] == evolution_id:
			chosen = choice
	if chosen.is_empty():
		return false
	evolutions.append(evolution_id)
	history.append({"event": "evolved", "offer": offer_id, "evolution": evolution_id, "reasons": chosen["reasons"]})
	pending_offer = {}
	return true


## Keeps the offer for later; nothing is lost.
func defer() -> void:
	if not pending_offer.is_empty():
		history.append({"event": "deferred", "offer": pending_offer["id"]})


## Adds experience. Returns the levels reached, lowest first. Each level adds 1 max hp
## to the torso and heals that point.
func gain_xp(amount: int) -> PackedInt32Array:
	var reached := PackedInt32Array()
	if amount <= 0:
		return reached
	xp += amount
	while level < LEVEL_XP.size() and xp >= LEVEL_XP[level]:
		level += 1
		reached.append(level)
		var torso := body.part("torso")
		if torso != null:
			torso.max_hp += 1
			torso.hp += 1
	return reached


func xp_to_next() -> int:
	if level >= LEVEL_XP.size():
		return 0
	return LEVEL_XP[level] - xp


## Milestone levels reached that have not had their Skill Selection opened yet.
func selections_due() -> int:
	var reached := 0
	for m in SKILL_MILESTONES:
		if level >= m:
			reached += 1
	return reached - milestone


## A free night at the depot: every part heals. A crippled part heals with a scar,
## which later growth can draw on.
func rest() -> void:
	for part_id: String in body.parts:
		var part: BodyPart = body.parts[part_id]
		if part.is_crippled() and not part.wounds.has("scar"):
			part.wounds.append("scar")
		for wound in ["crippled", "deaths_door"]:
			if part.wounds.has(wound):
				part.wounds.remove_at(part.wounds.find(wound))
		part.hp = part.max_hp


func available_actions(db: ContentDB) -> PackedStringArray:
	var out := BASE_ACTIONS.duplicate()
	for evo_id in evolutions:
		var def: EvolutionDef = db.evolutions.get(evo_id)
		if def == null:
			continue
		for action in def.grants_actions:
			if not out.has(action):
				out.append(action)
	return out


func to_dict() -> Dictionary:
	return {
		"id": id, "display_name": display_name, "origin_id": origin_id, "body_id": body_id,
		"bloodline_id": bloodline_id, "traits": Array(traits), "evolutions": Array(evolutions),
		"evidence": evidence.to_dict(), "milestone": milestone,
		"pending_offer": pending_offer.duplicate(true), "history": history.duplicate(true),
		"body": body.to_dict(), "xp": xp, "level": level,
	}


static func from_dict(data: Dictionary) -> Hero:
	var hero := Hero.new(str(data["id"]), str(data.get("display_name", "")))
	hero.origin_id = str(data.get("origin_id", ""))
	hero.body_id = str(data.get("body_id", ""))
	hero.bloodline_id = str(data.get("bloodline_id", ""))
	hero.traits = PackedStringArray(data.get("traits", []))
	hero.evolutions = PackedStringArray(data.get("evolutions", []))
	hero.evidence = EvidenceLedger.from_dict(data.get("evidence", {}))
	hero.milestone = int(data.get("milestone", 0))
	hero.pending_offer = (data.get("pending_offer", {}) as Dictionary).duplicate(true)
	hero.history = (data.get("history", []) as Array).duplicate(true)
	if data.has("body"):
		hero.body = Body.from_dict(data["body"])
	hero.xp = int(data.get("xp", 0))
	hero.level = int(data.get("level", 1))
	if not data.has("level") and hero.milestone > 0:
		# Older saves gave offers per homecoming: start them at the matching milestone level.
		hero.level = SKILL_MILESTONES[mini(hero.milestone, SKILL_MILESTONES.size()) - 1]
		hero.xp = LEVEL_XP[hero.level - 1]
	return hero
