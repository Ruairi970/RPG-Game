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

## Creation and the slower growth layers (Caves of Qud, Cataclysm).
const TRAIT_BUDGET := 3
const SKILL_RANKS: PackedInt32Array = [3, 8, 15]  # uses for ranks 1, 2, 3
const LINE_THRESHOLD := 3
## Skill uses: skill id -> count. Ranks unlock techniques, never percentages.
var skill_uses: Dictionary = {}
## Bloodline: exposure and use push the body along its line; at the threshold it
## awakens one of two ways, decided by how you have been fighting.
var line_points := 0
var awakening := ""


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


## Checks a build against the creator's rules. Returns "" if it is legal.
static func validate_build(db: ContentDB, origin: String, body_kind: String, trait_ids: PackedStringArray, bloodline: String) -> String:
	for pair in [[origin, CreationOption.KIND_ORIGIN], [body_kind, CreationOption.KIND_BODY], [bloodline, CreationOption.KIND_BLOODLINE]]:
		var opt: CreationOption = db.options.get(pair[0])
		if opt == null or opt.kind != pair[1]:
			return "bad_%s" % pair[1]
	var budget := TRAIT_BUDGET + (db.options[body_kind] as CreationOption).points
	var spent := 0
	var seen := {}
	for trait_id in trait_ids:
		var opt: CreationOption = db.options.get(trait_id)
		if opt == null or opt.kind != CreationOption.KIND_TRAIT or seen.has(trait_id):
			return "bad_trait"
		seen[trait_id] = true
		spent += opt.points
	if spent > budget:
		return "over_budget"
	return ""


## Makes a new survivor from creator choices. Returns {"ok", "hero", "error"}.
static func create(db: ContentDB, hero_id: String, hero_name: String, origin: String, body_kind: String, trait_ids: PackedStringArray, bloodline: String) -> Dictionary:
	var problem := validate_build(db, origin, body_kind, trait_ids, bloodline)
	if problem != "":
		return {"ok": false, "hero": null, "error": problem}
	var hero := Hero.new(hero_id, hero_name)
	hero.origin_id = origin
	hero.body_id = body_kind
	hero.traits = trait_ids.duplicate()
	hero.bloodline_id = bloodline
	for entry in (db.options[origin] as CreationOption).skills:
		var bits := entry.split(":")
		hero.skill_uses[bits[0]] = int(bits[1])
	var torso := hero.body.part("torso")
	torso.max_hp = maxi(1, torso.max_hp + hero.mod(db, "torso"))
	torso.hp = torso.max_hp
	return {"ok": true, "hero": hero, "error": ""}


## Every effect tag this hero carries: creator choices, awakening and skill techniques.
func effects(db: ContentDB) -> PackedStringArray:
	var out := PackedStringArray()
	var ids := PackedStringArray([origin_id, body_id, bloodline_id]) + traits
	for opt_id in ids:
		var opt: CreationOption = db.options.get(opt_id)
		if opt != null:
			out.append_array(opt.effects)
	if awakening != "":
		var line: CreationOption = db.options.get(bloodline_id)
		if line != null:
			for entry in line.awakenings:
				var bits := entry.split("|")
				if bits[0] == awakening:
					out.append(bits[3])
	if skill_rank("melee") >= 2:
		out.append("long_reach")
	if skill_rank("throwing") >= 2:
		out.append("verb:skip_stone")
	if skill_rank("first_aid") >= 2:
		out.append("verb:field_dressing")
	if skill_rank("mechanics") >= 2:
		out.append("unbreaking_crowbar")
	return out


## Sum of every "<name>:N" effect.
func mod(db: ContentDB, name: String) -> int:
	var total := 0
	for tag in effects(db):
		var bits := tag.split(":")
		if bits.size() == 2 and bits[0] == name and bits[1].is_valid_int():
			total += int(bits[1])
	return total


func has_effect(db: ContentDB, tag: String) -> bool:
	return effects(db).has(tag)


func skill_rank(skill: String) -> int:
	var uses := int(skill_uses.get(skill, 0))
	var rank := 0
	for needed in SKILL_RANKS:
		if uses >= needed:
			rank += 1
	return rank


## Adds skill uses. Returns the skills that gained a rank.
func add_skill_uses(uses: Dictionary) -> PackedStringArray:
	var ranked := PackedStringArray()
	for skill: String in uses:
		var before := skill_rank(skill)
		skill_uses[skill] = int(skill_uses.get(skill, 0)) + int(uses[skill])
		if skill_rank(skill) > before:
			ranked.append(skill)
	return ranked


## Moultkin's price: the best skill drops back to the start of its current rank, minus one.
func lose_best_rank() -> String:
	var best := ""
	for skill: String in skill_uses:
		if best == "" or int(skill_uses[skill]) > int(skill_uses[best]):
			best = skill
	if best == "" or skill_rank(best) == 0:
		return ""
	var rank := skill_rank(best)
	skill_uses[best] = SKILL_RANKS[rank - 1] - 1
	return best


## At the threshold the bloodline awakens the way your conduct points. Returns the
## awakening id, or "" if not yet (below the threshold, or conduct has not chosen).
func check_awakening(db: ContentDB) -> String:
	if awakening != "" or line_points < LINE_THRESHOLD:
		return ""
	var line: CreationOption = db.options.get(bloodline_id)
	if line == null:
		return ""
	var best := ""
	var best_score := 0
	for entry in line.awakenings:
		var bits := entry.split("|")
		var score := 0
		for key: String in evidence.snapshot():
			if key == bits[2] or key.begins_with(bits[2] + ":"):
				score += evidence.total(key)
		if score > best_score:
			best = bits[0]
			best_score = score
	awakening = best
	return best


func awakening_name(db: ContentDB) -> String:
	var line: CreationOption = db.options.get(bloodline_id)
	if line == null:
		return ""
	for entry in line.awakenings:
		var bits := entry.split("|")
		if bits[0] == awakening:
			return bits[1]
	return ""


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
	for tag in effects(db):
		if tag.begins_with("verb:") and not out.has(tag.trim_prefix("verb:")):
			out.append(tag.trim_prefix("verb:"))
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
		"skill_uses": skill_uses.duplicate(), "line_points": line_points, "awakening": awakening,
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
	for skill: String in data.get("skill_uses", {}):
		hero.skill_uses[skill] = int(data["skill_uses"][skill])
	hero.line_points = int(data.get("line_points", 0))
	hero.awakening = str(data.get("awakening", ""))
	hero.xp = int(data.get("xp", 0))
	hero.level = int(data.get("level", 1))
	if not data.has("level") and hero.milestone > 0:
		# Older saves gave offers per homecoming: start them at the matching milestone level.
		hero.level = SKILL_MILESTONES[mini(hero.milestone, SKILL_MILESTONES.size()) - 1]
		hero.xp = LEVEL_XP[hero.level - 1]
	return hero
