class_name Hero
extends RefCounted
## The persistent survivor: identity, attributes, earned history and class.

const BASE_ACTIONS: PackedStringArray = ["move", "strike", "throw_noise", "guard", "brace"]

var id: String
var display_name: String
var origin_id: String = ""
var body_id: String = ""
var bloodline_id: String = ""
var traits: PackedStringArray = []
## The hero's body persists between fights and expeditions, wounds included.
var body := Body.humanoid(8, 4, 4)

## Levels (docs/design/progression.md): 100 XP a level from Qud's mix (creatures by
## level gap, quests, first visits and secrets), cap 12.
## Levels 2-5 give 2 attribute points each. At level 5 the class gate opens and XP
## stops turning into levels until a class is chosen (it is kept, not lost).
## From level 6 the class adds its growth vector every level.
const XP_PER_LEVEL := 100
const KILL_XP_PER_LEVEL := 5
const FIRST_VISIT_XP := 25
const LEVEL_CAP := 12
const CLASS_GATE := 5
const SPECIALISATION_LEVEL := 9
const EVOLUTION_LEVEL := 12
var xp := 0
var visited: PackedStringArray = []  # zones already entered; the first visit pays once
## Standing with each faction, -600 to 600 (Caves of Qud's scale), and why it moved.
var reputation: Dictionary = {}
var reputation_log: Array = []  # [{"faction", "amount", "reason"}], oldest first
var quests: Dictionary = {}  # quest id -> {"steps_done": [step ids], "done": bool} (see Quests)
var flags: Dictionary = {}  # things the world remembers you did or were told, by name
## The salt rite (Caves of Qud's water ritual): person id -> {"balance", "told": [gossip keys],
## "shared": [secret ids]}.
var rites: Dictionary = {}
## Secrets you know: secret id -> {"text", "from"} (Qud's journal secrets, tradeable once each).
var secrets: Dictionary = {}
## Where each skill's ranks came from beyond use: skill id -> ["trainer:<id>", "system", ...].
## Kept open so the System can grant skills later, as in Path of Dragons (Ruairi 11:27).
var skill_sources: Dictionary = {}
## Recipes and mods learned beyond the archetype's own (RecipeDef ids), e.g. taught in the rite.
var recipes: PackedStringArray = []
var level := 1

## Attributes (Attributes.ORDER). `unspent` points wait to be placed; `draft` holds
## placed points until confirmed, so they can be taken back.
var attrs: Dictionary = Attributes.base()
var unspent := 0
var draft: Dictionary = {}
var archetype_id := ""
var class_id := ""
## Hidebound forms: "ordinary", "hunter", "shell".
var form := "ordinary"
var journal := Journal.new()

const FORMS := {
	"ordinary": {},
	"hunter": {"str": 4, "dex": 4},
	"shell": {"con": 6, "str": 3, "dex": -2},
}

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
static func create(db: ContentDB, hero_id: String, hero_name: String, origin: String, body_kind: String, trait_ids: PackedStringArray, bloodline: String, archetype: String = "", allocation: Dictionary = {}) -> Dictionary:
	var problem := validate_build(db, origin, body_kind, trait_ids, bloodline)
	if problem != "":
		return {"ok": false, "hero": null, "error": problem}
	var open := db.archetypes_for(origin)
	if archetype == "":
		archetype = open[0] if not open.is_empty() else ""
	if not open.has(archetype):
		return {"ok": false, "hero": null, "error": "archetype_not_open"}
	if allocation.is_empty():
		allocation = Attributes.SUGGESTED.get(archetype, {})
	var placed := 0
	for key: String in allocation:
		var placed_value := Attributes.START + int(allocation[key])
		if not Attributes.is_attr(key) or placed_value < Attributes.CREATION_MIN or placed_value > Attributes.CREATION_MAX:
			return {"ok": false, "hero": null, "error": "bad_attribute"}
		placed += int(allocation[key])
	if placed > Attributes.CREATION_POINTS:
		return {"ok": false, "hero": null, "error": "too_many_points"}
	var hero := Hero.new(hero_id, hero_name)
	hero.origin_id = origin
	hero.body_id = body_kind
	hero.traits = trait_ids.duplicate()
	hero.bloodline_id = bloodline
	hero.archetype_id = archetype
	for key: String in allocation:
		hero.attrs[key] = int(hero.attrs[key]) + int(allocation[key])
	hero.unspent = Attributes.CREATION_POINTS - placed
	for entry in (db.options[origin] as CreationOption).skills:
		var bits := entry.split(":")
		hero.skill_uses[bits[0]] = int(bits[1])
	hero.refresh_body(db)
	for part_id: String in hero.body.parts:
		var part: BodyPart = hero.body.parts[part_id]
		part.hp = part.max_hp
	hero.journal.record("awakened", archetype, {"level": 1, "phase": Journal.PHASE_AWAKENED, "actor": hero_id, "target": archetype,
		"text": "The System woke you as a %s, from your life as a %s." % [db.options[archetype].display_name, db.options[origin].display_name.to_lower()]})
	return {"ok": true, "hero": hero, "error": ""}


func phase() -> String:
	if class_id != "":
		return Journal.PHASE_CLASSED
	if archetype_id != "":
		return Journal.PHASE_AWAKENED
	return Journal.PHASE_BEFORE_AWAKENING


## Records a deed in My Path with the hero's level and phase. Returns true if new.
func note(kind: String, key: String, data: Dictionary) -> bool:
	var full := data.duplicate()
	full["level"] = level
	full["phase"] = phase()
	if not full.has("actor"):
		full["actor"] = id
	return journal.record(kind, key, full)


## Derived values from confirmed attributes, plus creator effects, the active form
## and any extra temporary bonus.
func derived(db: ContentDB, bonus: Dictionary = {}) -> Dictionary:
	var temp: Dictionary = (FORMS.get(form, {}) as Dictionary).duplicate()
	for key: String in bonus:
		temp[key] = int(temp.get(key, 0)) + int(bonus[key])
	var out := Attributes.derive(attrs, temp, {})
	out["torso"] = maxi(1, int(out["torso"]) + mod(db, "torso"))
	out["speed"] = maxi(1, int(out["speed"]) + mod(db, "speed"))
	return out


## Rebuilds every part's maximum from the current attributes and form. Never heals:
## current hp is only ever clamped down.
func refresh_body(db: ContentDB) -> void:
	var d := derived(db)
	for part_id: String in body.parts:
		var part: BodyPart = body.parts[part_id]
		match part_id:
			"torso":
				part.max_hp = int(d["torso"])
			"head":
				part.max_hp = int(d["head"])
			_:
				part.max_hp = int(d["limb"])
		part.hp = mini(part.hp, part.max_hp)


## Places one unspent point in the draft. Returns "" or a reason.
func draft_point(key: String) -> String:
	if not Attributes.is_attr(key):
		return "bad_attribute"
	if unspent <= 0:
		return "no_points"
	unspent -= 1
	draft[key] = int(draft.get(key, 0)) + 1
	return ""


func undraft_point(key: String) -> String:
	if int(draft.get(key, 0)) <= 0:
		return "nothing_placed"
	draft[key] = int(draft[key]) - 1
	if int(draft[key]) == 0:
		draft.erase(key)
	unspent += 1
	return ""


func confirm_points(db: ContentDB) -> void:
	for key: String in draft:
		attrs[key] = int(attrs[key]) + int(draft[key])
	draft = {}
	refresh_body(db)


## At the gate with no class yet: XP is being held.
func at_class_gate() -> bool:
	return level >= CLASS_GATE and class_id == "" and archetype_id != ""


## Takes a class at the gate. Applies any held levels. Returns "" or a reason.
func choose_class(db: ContentDB, chosen: String) -> String:
	if not at_class_gate():
		return "not_at_gate"
	var def: ClassDef = db.classes.get(chosen)
	if def == null or def.archetype != archetype_id:
		return "not_your_archetype"
	if not def.offered:
		return "not_offered"
	var check := ClassRules.check(def, journal)
	if not check["eligible"]:
		return "not_earned"
	note("class_chosen", chosen, {"target": chosen, "text": "You became a %s at level %d." % [def.display_name, level]})
	class_id = chosen
	gain_xp(0, db)
	return ""


## The gate's offers for this archetype, baseline first: each with whether it is earned, the
## progress toward it, the path entries that earned it, and what it gives.
func class_offers(db: ContentDB) -> Array:
	var out: Array = []
	for cid in db.classes_of(archetype_id):
		var def: ClassDef = db.classes[cid]
		if not def.offered:
			continue
		var check := ClassRules.check(def, journal)
		out.append({"id": cid, "name": def.display_name, "baseline": def.baseline, "eligible": check["eligible"],
			"progress": check["progress"], "because": check["because"], "growth": def.growth,
			"action": def.actions[0] if not def.actions.is_empty() else "", "description": def.description,
			"passive": def.passive_text, "hint": def.hint, "trade_off": def.trade_off})
	return out


## Every effect tag this hero carries: creator choices, awakening and skill techniques.
func effects(db: ContentDB) -> PackedStringArray:
	var out := PackedStringArray()
	var ids := PackedStringArray([origin_id, body_id, bloodline_id, archetype_id]) + traits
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
	var cls: ClassDef = db.classes.get(class_id)
	if cls != null:
		out.append_array(cls.passive)
		for action in cls.actions:
			out.append("verb:" + action)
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


## Raises a skill one rank from a source other than use: a trainer ("trainer:<id>") now, the
## System later. Returns false at the top rank.
func teach(skill: String, source: String) -> bool:
	var rank := skill_rank(skill)
	if rank >= SKILL_RANKS.size():
		return false
	skill_uses[skill] = maxi(int(skill_uses.get(skill, 0)), SKILL_RANKS[rank])
	if not skill_sources.has(skill):
		skill_sources[skill] = []
	(skill_sources[skill] as Array).append(source)
	return true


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
		score += journal.of_kind(bits[2]).size()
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


## Adds experience. Returns the levels reached, lowest first. At the class gate
## the XP is kept but no level comes until a class is chosen.
func gain_xp(amount: int, db: ContentDB = null) -> PackedInt32Array:
	var reached := PackedInt32Array()
	xp += maxi(0, amount)
	while level < LEVEL_CAP and xp >= level * XP_PER_LEVEL and not at_class_gate():
		level += 1
		reached.append(level)
		if level <= Attributes.LAST_FREE_POINT_LEVEL:
			unspent += Attributes.POINTS_PER_LEVEL
		elif db != null and db.classes.has(class_id):
			Attributes.add_vector(attrs, (db.classes[class_id] as ClassDef).growth)
	if db != null and not reached.is_empty():
		refresh_body(db)
	return reached


## Experience for a kill: 5 per level the creature stands above you, counted from 3
## below. Creatures 3 or more levels under you pay nothing.
func kill_xp(creature_level: int) -> int:
	return KILL_XP_PER_LEVEL * maxi(0, creature_level - level + 3)


## Entering a zone for the first time pays FIRST_VISIT_XP. Returns the XP gained.
func visit(zone_id: String, db: ContentDB = null) -> int:
	if visited.has(zone_id):
		return 0
	visited.append(zone_id)
	gain_xp(FIRST_VISIT_XP, db)
	return FIRST_VISIT_XP


func quest_state(quest_id: String) -> Dictionary:
	return quests.get(quest_id, {})


func reputation_with(faction: String) -> int:
	return int(reputation.get(faction, 0))


## Moves your standing with a faction (clamped to -600..600) and remembers why.
func change_reputation(faction: String, amount: int, reason: String) -> void:
	reputation[faction] = clampi(reputation_with(faction) + amount, -600, 600)
	reputation_log.append({"faction": faction, "amount": amount, "reason": reason})


func xp_to_next() -> int:
	if level >= LEVEL_CAP:
		return 0
	return maxi(0, level * XP_PER_LEVEL - xp)


## A free night at the depot: every part heals. A crippled part heals with a scar,
## which later growth can draw on.
func rest() -> void:
	for part_id: String in body.parts:
		var part: BodyPart = body.parts[part_id]
		if part.is_crippled() and not part.wounds.has("scar"):
			part.wounds.append("scar")
		for wound in ["crippled", "critical", "deaths_door"]:
			if part.wounds.has(wound):
				part.wounds.remove_at(part.wounds.find(wound))
		part.hp = part.max_hp


func available_actions(db: ContentDB) -> PackedStringArray:
	var out := BASE_ACTIONS.duplicate()
	for tag in effects(db):
		if tag.begins_with("verb:") and not out.has(tag.trim_prefix("verb:")):
			out.append(tag.trim_prefix("verb:"))
	var cls: ClassDef = db.classes.get(class_id)
	if cls != null:
		for action in cls.actions:
			if not out.has(action):
				out.append(action)
	return out


func to_dict() -> Dictionary:
	return {
		"id": id, "display_name": display_name, "origin_id": origin_id, "body_id": body_id,
		"bloodline_id": bloodline_id, "traits": Array(traits),
		"body": body.to_dict(), "xp": xp, "level": level, "visited": Array(visited),
		"skill_uses": skill_uses.duplicate(), "line_points": line_points, "awakening": awakening,
		"attrs": attrs.duplicate(), "unspent": unspent, "draft": draft.duplicate(),
		"archetype_id": archetype_id, "class_id": class_id, "form": form, "journal": journal.to_dict(),
		"reputation": reputation.duplicate(), "reputation_log": reputation_log.duplicate(true),
		"quests": quests.duplicate(true), "flags": flags.duplicate(),
		"rites": rites.duplicate(true), "secrets": secrets.duplicate(true), "skill_sources": skill_sources.duplicate(true), "recipes": Array(recipes),
	}


static func from_dict(data: Dictionary) -> Hero:
	var hero := Hero.new(str(data["id"]), str(data.get("display_name", "")))
	hero.origin_id = str(data.get("origin_id", ""))
	hero.body_id = str(data.get("body_id", ""))
	hero.bloodline_id = str(data.get("bloodline_id", ""))
	hero.traits = PackedStringArray(data.get("traits", []))
	if data.has("body"):
		hero.body = Body.from_dict(data["body"])
	for skill: String in data.get("skill_uses", {}):
		hero.skill_uses[skill] = int(data["skill_uses"][skill])
	hero.line_points = int(data.get("line_points", 0))
	hero.awakening = str(data.get("awakening", ""))
	hero.xp = int(data.get("xp", 0))
	for faction: String in data.get("reputation", {}):
		hero.reputation[faction] = int(data["reputation"][faction])
	hero.reputation_log = JsonUtil.decode(data.get("reputation_log", []))
	hero.quests = JsonUtil.decode(data.get("quests", {}))
	hero.flags = JsonUtil.decode(data.get("flags", {}))
	hero.rites = JsonUtil.decode(data.get("rites", {}))
	hero.secrets = JsonUtil.decode(data.get("secrets", {}))
	hero.skill_sources = JsonUtil.decode(data.get("skill_sources", {}))
	hero.recipes = PackedStringArray(data.get("recipes", []))
	hero.visited = PackedStringArray(data.get("visited", []))
	hero.level = clampi(int(data.get("level", 1)), 1, LEVEL_CAP)
	if not data.has("attrs"):
		# Saves from before the progression pivot: keep the level, give its points to place.
		hero.xp = (hero.level - 1) * XP_PER_LEVEL
		hero.unspent = Attributes.CREATION_POINTS + Attributes.POINTS_PER_LEVEL * (mini(hero.level, Attributes.LAST_FREE_POINT_LEVEL) - 1)
	else:
		for key in Attributes.ORDER:
			hero.attrs[key] = int(data["attrs"].get(key, Attributes.START))
		hero.unspent = int(data.get("unspent", 0))
		for key: String in data.get("draft", {}):
			hero.draft[key] = int(data["draft"][key])
	hero.archetype_id = str(data.get("archetype_id", ""))
	hero.class_id = str(data.get("class_id", ""))
	hero.form = str(data.get("form", "ordinary"))
	hero.journal = Journal.from_dict(data.get("journal", {}))
	return hero
