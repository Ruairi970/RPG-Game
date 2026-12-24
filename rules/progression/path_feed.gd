class_name PathFeed
extends RefCounted
## Reads the deeds a zone recorded since `from_index` and, for each one the hero earned that a
## path rule matches, notes it on the hero's path once per key (Q8.1, docs/plans/q8-classes.md).


static func observe(zone: Zone, from_index: int) -> void:
	var hero := zone.hero_data
	if hero == null or zone.db == null:
		return
	for i in range(maxi(0, from_index), zone.deeds.entries.size()):
		var deed: Dictionary = zone.deeds.entries[i]
		if str(deed.get("credit", "")) != DeedLog.CREDIT_PLAYER:
			continue
		for rid: String in zone.db.path_rules:
			var rule: PathRuleDef = zone.db.path_rules[rid]
			if rule.deed == str(deed["type"]) and _matches(rule, deed):
				_note(zone, hero, rule, deed)


static func _matches(rule: PathRuleDef, deed: Dictionary) -> bool:
	for field: String in rule.where:
		var value := str(deed.get(field, ""))
		var ok := false
		for pattern: String in rule.where[field]:
			if value.match(pattern):
				ok = true
				break
		if not ok:
			return false
	return true


static func _note(zone: Zone, hero: Hero, rule: PathRuleDef, deed: Dictionary) -> void:
	var key := PackedStringArray([rule.id])
	for field in rule.key_fields:
		key.append(str(deed.get(field, "")))
	var named := str(deed.get(rule.name_field, ""))
	var data := {"target": named, "site": zone.id, "turn": zone.turn(), "source": str(deed.get("id", "")),
		"text": rule.text.replace("{name}", name_of(zone, named))}
	for field in rule.fields:
		data[field] = deed.get(field, "")
	hero.note(rule.kind, "|".join(key), data)


## Plain words for an entity, recipe or blueprint id.
static func name_of(zone: Zone, thing: String) -> String:
	if zone.entities.has(thing):
		return zone.name_of(thing)
	if zone.db.recipes.has(thing):
		return (zone.db.recipes[thing] as RecipeDef).display_name
	var bp := zone.db.blueprints.resolved(thing)
	if not bp.is_empty():
		var render: Dictionary = (bp["parts"] as Dictionary).get("Render", {})
		return str(render.get("name", bp.get("display_name", thing)))
	return thing
