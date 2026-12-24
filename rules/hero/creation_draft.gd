class_name CreationDraft
extends RefCounted
## A survivor being made, step by step in Caves of Qud's order: origin (our genotype and
## calling), archetype (opened by the origin's aspects), body with bloodline and traits,
## point-buy attributes, a name, and a summary. Scene-free: the creation screen reads it.

const STEPS: PackedStringArray = ["origin", "archetype", "body", "attributes", "name", "summary"]

var db: ContentDB
var origin := ""
var archetype := ""
var body_kind := "ordinary"
var bloodline := "coppervein"
var traits := PackedStringArray()
var allocation: Dictionary = {}  # attribute -> points placed (negative: lowered for points)
var name := ""


func _init(content: ContentDB) -> void:
	db = content


## The choices on a step: [{id, name, text, kind, chosen, enabled, why}].
func options(step: String) -> Array:
	var out: Array = []
	match step:
		"origin":
			for id in db.options_of(CreationOption.KIND_ORIGIN):
				var opt := _opt(id)
				out.append(_entry(opt, origin == id, true, "Aspects: %s." % _and(opt.aspects)))
		"archetype":
			for id in db.options_of(CreationOption.KIND_ARCHETYPE):
				var opt := _opt(id)
				var missing := _missing_aspects(id)
				var why := ""
				if origin == "":
					why = "Choose an origin first."
				elif not missing.is_empty():
					why = "Needs the %s aspect%s; a %s has %s." % [_and(missing), "s" if missing.size() > 1 else "", _opt(origin).display_name, _and(_opt(origin).aspects)]
				out.append(_entry(opt, archetype == id, why == "", why))
		"body":
			for kind in [CreationOption.KIND_BODY, CreationOption.KIND_BLOODLINE, CreationOption.KIND_TRAIT]:
				for id in db.options_of(kind):
					var opt := _opt(id)
					var chosen: bool = body_kind == id or bloodline == id or traits.has(id)
					var why := ""
					if kind == CreationOption.KIND_TRAIT and not chosen and opt.points > trait_points_left():
						why = "Costs %d trait point%s; you have %d left." % [opt.points, "" if opt.points == 1 else "s", trait_points_left()]
					out.append(_entry(opt, chosen, why == "", why))
	return out


## Picks an option on a step (a trait toggles). Returns whether it took.
func choose(step: String, id: String) -> bool:
	var opt := _opt(id)
	if opt == null:
		return false
	match step:
		"origin":
			if opt.kind != CreationOption.KIND_ORIGIN:
				return false
			origin = id
			if archetype != "" and not _missing_aspects(archetype).is_empty():
				archetype = ""
			return true
		"archetype":
			if opt.kind != CreationOption.KIND_ARCHETYPE or origin == "" or not _missing_aspects(id).is_empty():
				return false
			archetype = id
			return true
		"body":
			match opt.kind:
				CreationOption.KIND_BODY:
					body_kind = id
					return true
				CreationOption.KIND_BLOODLINE:
					bloodline = id
					return true
				CreationOption.KIND_TRAIT:
					if traits.has(id):
						traits.remove_at(traits.find(id))
						return true
					if opt.points > trait_points_left():
						return false
					traits.append(id)
					return true
	return false


func trait_points_left() -> int:
	var budget := Hero.TRAIT_BUDGET + _opt(body_kind).points
	for id in traits:
		budget -= _opt(id).points
	return budget


func value(key: String) -> int:
	return Attributes.START + int(allocation.get(key, 0))


func points_left() -> int:
	var left := Attributes.CREATION_POINTS
	for key: String in allocation:
		left -= int(allocation[key])
	return left


## One point into an attribute (up to 8). Returns whether it took.
func raise(key: String) -> bool:
	if not Attributes.is_attr(key) or points_left() <= 0 or value(key) >= Attributes.CREATION_MAX:
		return false
	allocation[key] = int(allocation.get(key, 0)) + 1
	return true


## One point out of an attribute (down to 2), back to spend. Returns whether it took.
func lower(key: String) -> bool:
	if not Attributes.is_attr(key) or value(key) <= Attributes.CREATION_MIN:
		return false
	allocation[key] = int(allocation.get(key, 0)) - 1
	return true


## What still stops the survivor being made: "" or no_origin, no_archetype, over_budget,
## no_name, or a rule's reason.
func problem() -> String:
	if origin == "":
		return "no_origin"
	if archetype == "":
		return "no_archetype"
	if trait_points_left() < 0:
		return "over_budget"
	if name.strip_edges() == "":
		return "no_name"
	return Hero.validate_build(db, origin, body_kind, traits, bloodline)


## The summary step's lines: who they are, their attributes, and what those do in play.
func summary() -> PackedStringArray:
	var out := PackedStringArray()
	var who := [name.strip_edges() if name.strip_edges() != "" else "(no name yet)"]
	for id in [origin, archetype]:
		if id != "":
			who.append(_opt(id).display_name)
	out.append(", ".join(who))
	var bits := PackedStringArray()
	var vals := {}
	for key in Attributes.ORDER:
		vals[key] = value(key)
		bits.append("%s %d" % [Attributes.NAMES[key], value(key)])
	out.append(", ".join(bits))
	var d := Attributes.derive(vals)
	out.append("Body: torso %d, head %d, limbs %d. Speed %d. Energy %d." % [int(d["torso"]), int(d["head"]), int(d["limb"]), int(d["speed"]), int(d["max_energy"])])
	var presence := value("eth")
	var pct := clampi(Trade.BASE_PERCENT + Trade.PERCENT_PER_PRESENCE * presence, Trade.MIN_PERCENT, Trade.MAX_PERCENT)
	out.append("Trade presence %d: you pay value / 0.%02d and are paid value x 0.%02d." % [presence, pct, pct])
	out.append("Notice hidden things at %d (Dexterity + Ethera); searching adds %d." % [value("dex") + value("eth"), Zone.SEARCH_BONUS])
	var body := [_opt(body_kind).display_name, _opt(bloodline).display_name]
	for id in traits:
		body.append(_opt(id).display_name)
	out.append("Body and blood: %s." % ", ".join(body))
	if archetype != "":
		out.append("Kit: %s." % Zones.kit_words(archetype, db))
	return out


## Makes the survivor: Hero.create's {ok, hero, error}.
func build() -> Dictionary:
	var why := problem()
	if why != "":
		return {"ok": false, "hero": null, "error": why}
	return Hero.create(db, "hero", name.strip_edges(), origin, body_kind, traits, bloodline, archetype, allocation)


func _opt(id: String) -> CreationOption:
	return db.options.get(id) as CreationOption


func _missing_aspects(arch_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	if origin == "":
		return _opt(arch_id).aspects
	for aspect in _opt(arch_id).aspects:
		if not _opt(origin).aspects.has(aspect):
			out.append(aspect)
	return out


func _entry(opt: CreationOption, chosen: bool, enabled: bool, why: String) -> Dictionary:
	return {"id": opt.id, "name": opt.display_name, "text": opt.description, "kind": opt.kind, "chosen": chosen, "enabled": enabled, "why": why}


static func _and(words: PackedStringArray) -> String:
	if words.size() <= 1:
		return "".join(words)
	return "%s and %s" % [", ".join(words.slice(0, words.size() - 1)), words[words.size() - 1]]
