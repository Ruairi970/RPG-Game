class_name Crafting
extends RefCounted
## Materials, recipes and mods (Caves of Qud's tinkering, deterministic). Take an item apart
## for its fixed yield; a carried toolkit adds one of its first material. Craft an item from a
## recipe you know (your archetype's, or one taught in the salt rite). Put a mod on an item: at
## most 3, each once, only on what it fits. Each is one action.

const MAX_MODS := 3
const TOOLKIT := "toolkit"


## Whether the hero knows a recipe or mod: from their archetype's kit or learned.
static func knows(hero: Hero, db: ContentDB, recipe_id: String) -> bool:
	if hero == null or not db.recipes.has(recipe_id):
		return false
	if hero.recipes.has(recipe_id):
		return true
	var opt: CreationOption = db.options.get(hero.archetype_id)
	return opt != null and opt.recipes.has(recipe_id)


static func recipe_name(db: ContentDB, recipe_id: String) -> String:
	var def: RecipeDef = db.recipes.get(recipe_id)
	return def.display_name if def != null else recipe_id.replace("_", " ")


## How many of a blueprint someone carries, counting stacks.
static func count(zone: Zone, holder: Entity, blueprint: String) -> int:
	var n := 0
	for item_id in (holder.get_part("Inventory") as Inventory).items:
		var item: Entity = zone.entities.get(item_id)
		if item != null and item.blueprint == blueprint:
			var stack := item.get_part("Stack") as Stack
			n += stack.count if stack != null else 1
	return n


static func has_all(zone: Zone, holder: Entity, needs: Dictionary) -> bool:
	for bp_id: String in needs:
		if count(zone, holder, bp_id) < int(needs[bp_id]):
			return false
	return true


## Uses up materials from the holder's pack.
static func use_up(zone: Zone, holder: Entity, needs: Dictionary) -> void:
	var inv := holder.get_part("Inventory") as Inventory
	for bp_id: String in needs:
		var left := int(needs[bp_id])
		for item_id in inv.items.duplicate():
			var item: Entity = zone.entities.get(item_id)
			if left <= 0 or item == null or item.blueprint != bp_id:
				continue
			var stack := item.get_part("Stack") as Stack
			if stack != null and stack.count > left:
				stack.count -= left
				left = 0
			else:
				left -= stack.count if stack != null else 1
				inv.take_out(item_id)
				zone.entities.erase(item_id)
				zone.arrival.erase(item_id)


## {blueprint: count} that taking the item apart would give, with the toolkit's extra one.
static func yield_of(zone: Zone, holder: Entity, item_id: String) -> Dictionary:
	var item: Entity = zone.entities.get(item_id)
	var y := item.get_part("Yield") as Yield if item != null else null
	if y == null or y.yields.is_empty():
		return {}
	var out := {}
	for bp_id: String in y.yields:
		out[bp_id] = int(y.yields[bp_id])
	if holder != null and count(zone, holder, TOOLKIT) > 0:
		var first: String = out.keys()[0]
		out[first] = int(out[first]) + 1
	return out


## "Takes apart into 2 scrap iron and 1 timber (the toolkit adds 1).", or "".
static func yield_words(zone: Zone, item_id: String) -> String:
	var out := yield_of(zone, zone.hero(), item_id)
	if out.is_empty():
		return ""
	var bits := PackedStringArray()
	for bp_id: String in out:
		bits.append("%d %s" % [int(out[bp_id]), str(zone.db.blueprints.defs[bp_id].display_name).to_lower()])
	var tool := " (the toolkit adds 1)" if count(zone, zone.hero(), TOOLKIT) > 0 else ""
	return "Takes apart into %s%s." % [" and ".join(bits), tool]


## Takes a carried item apart, or a heavy thing lying beside you (driftwood, a broken fence).
## Returns "" or the reason it can't.
static func take_apart(zone: Zone, holder: Entity, item_id: String) -> String:
	var inv := holder.get_part("Inventory") as Inventory
	var thing: Entity = zone.entities.get(item_id)
	var lying := thing != null and not inv.items.has(item_id) and thing.pos != Zone.CARRIED and not zone.is_hidden(thing) and not Zone.is_light(thing)
	if not inv.items.has(item_id) and not lying:
		return "not_carried"
	if lying and thing.pos != holder.pos and not TileGrid.is_adjacent(holder.pos, thing.pos):
		return "out_of_reach"
	var box := thing.get_part("ItemContainer") as ItemContainer if thing != null else null
	if lying and box != null and box.owner != "" and box.owner != holder.id:
		return "not_yours"
	var out := yield_of(zone, holder, item_id)
	if out.is_empty():
		return "nothing_to_take"
	var what := thing.blueprint
	var held := thing.get_part("Inventory") as Inventory
	if lying and held != null:
		for inside in held.items.duplicate():
			held.take_out(inside)
			(zone.entities[inside] as Entity).pos = thing.pos
	if inv.items.has(item_id):
		inv.take_out(item_id)
	zone.entities.erase(item_id)
	zone.arrival.erase(item_id)
	_give(zone, holder, out)
	zone.deeds.record("took_apart", zone.turn(), {"actor": holder.id, "item": what, "yield": out.duplicate(), "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	return ""


## Makes an item from a known recipe. Returns "" or the reason it can't.
static func craft(zone: Zone, holder: Entity, recipe_id: String) -> String:
	var def: RecipeDef = zone.db.recipes.get(recipe_id)
	if def == null or def.kind != "item":
		return "unknown_recipe"
	if not knows(zone.hero_data, zone.db, recipe_id):
		return "unknown_recipe"
	if not has_all(zone, holder, def.needs):
		return "missing_materials"
	use_up(zone, holder, def.needs)
	_give(zone, holder, {def.makes: def.makes_count})
	zone.deeds.record("crafted", zone.turn(), {"actor": holder.id, "recipe": recipe_id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	return ""


static func mods_of(item: Entity) -> PackedStringArray:
	var m := item.get_part("Mods") as Mods
	return m.list.duplicate() if m != null else PackedStringArray()


## Whether the mod fits the item: "armour" fits what you wear for armour, a class fits weapons of it.
static func fits(def: RecipeDef, item: Entity) -> bool:
	var wear := item.get_part("Wearable") as Wearable
	if def.fits.has("armour") and wear != null and wear.av > 0:
		return true
	var w := item.get_part("MeleeWeapon") as MeleeWeapon
	return w != null and def.fits.has(w.weapon_class)


## Why the mod can't go on the item now, or "".
static func mod_refusal(zone: Zone, holder: Entity, recipe_id: String, item_id: String) -> String:
	var def: RecipeDef = zone.db.recipes.get(recipe_id)
	var item: Entity = zone.entities.get(item_id)
	if item == null or not (holder.get_part("Inventory") as Inventory).items.has(item_id):
		return "not_carried"
	if def == null or def.kind != "mod":
		return "unknown_recipe"
	var by_tool := def.anyone_with != "" and count(zone, holder, def.anyone_with) > 0
	if not knows(zone.hero_data, zone.db, recipe_id) and not by_tool:
		return "unknown_recipe"
	if not fits(def, item):
		return "mod_does_not_fit"
	var mods := mods_of(item)
	if mods.has(recipe_id):
		return "already_modded"
	if mods.size() >= MAX_MODS:
		return "too_many_mods"
	if not has_all(zone, holder, def.needs):
		return "missing_materials"
	return ""


## Puts a mod on a carried item. Returns "" or the reason it can't.
static func mod(zone: Zone, holder: Entity, recipe_id: String, item_id: String) -> String:
	var reason := mod_refusal(zone, holder, recipe_id, item_id)
	if reason != "":
		return reason
	var def: RecipeDef = zone.db.recipes[recipe_id]
	var item: Entity = zone.entities[item_id]
	use_up(zone, holder, def.needs)
	apply_mod(zone, item, recipe_id)
	zone.deeds.record("modded", zone.turn(), {"actor": holder.id, "item": item.blueprint, "mod": recipe_id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	return ""


## Puts a mod's effect and name on an item, paying nothing (mod() pays; a relic comes with its
## mods from history, Lore).
static func apply_mod(zone: Zone, item: Entity, recipe_id: String) -> void:
	var def: RecipeDef = zone.db.recipes[recipe_id]
	var w := item.get_part("MeleeWeapon") as MeleeWeapon
	if w != null and def.effect.has("pv"):
		w.pv += int(def.effect["pv"])
		w.max_pv += int(def.effect["pv"])
	var wear := item.get_part("Wearable") as Wearable
	if wear != null and def.effect.has("av"):
		wear.av += int(def.effect["av"])
	var m := item.get_part("Mods") as Mods
	var render := item.get_part("Render") as Render
	if m == null:
		m = item.add_part(PartRegistry.create("Mods")) as Mods
		m.base_name = render.name if render != null else ""
	m.list.append(recipe_id)
	if render != null:
		var names := PackedStringArray()
		for id: String in m.list:
			names.append(recipe_name(zone.db, id))
		render.name = "%s (%s)" % [m.base_name, ", ".join(names)]


## Makes new things and gives them to `holder`: {blueprint: count}.
static func give_made(zone: Zone, holder: Entity, what: Dictionary) -> void:
	_give(zone, holder, what)


static func _give(zone: Zone, holder: Entity, what: Dictionary) -> void:
	for bp_id: String in what:
		for i in int(what[bp_id]):
			var n := zone.entities.size()
			while zone.entities.has("%s_%s_made_%d" % [zone.id, bp_id, n]):
				n += 1
			# The zone's id keeps the id unique when the thing is carried into another zone.
			var made := zone.db.blueprints.spawn(bp_id, "%s_%s_made_%d" % [zone.id, bp_id, n])
			zone.give(holder, made)
