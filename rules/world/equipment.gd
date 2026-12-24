class_name Equipment
extends RefCounted
## Wearing and taking off (Caves of Qud's equipment by slot). A body part holds one item in each
## of its slots; worn items stay carried. Our wounds are per part, so armour guards the parts it
## covers rather than one shared pool.


## The body part a slot belongs to ("hand_l" -> "arm_l"), or "".
static func part_of_slot(slot: String) -> String:
	for part_id: String in Body.SLOTS:
		if (Body.SLOTS[part_id] as Array).has(slot):
			return part_id
	return ""


## The slot `item_id` would go in on `e`, or "" with why in `why[0]`.
static func free_slot(zone: Zone, e: Entity, item_id: String, why: Array = []) -> String:
	var item: Entity = zone.entities.get(item_id)
	var wear := item.get_part("Wearable") as Wearable if item != null else null
	if wear == null:
		why.append("not_wearable")
		return ""
	var inv := e.get_part("Inventory") as Inventory
	var body := (e.get_part("Anatomy") as Anatomy).body
	var has := body.slots()
	var fits := false
	for slot: String in wear.slots:
		if not has.has(slot):
			continue
		fits = true
		if not inv.worn.has(slot):
			return slot
	why.append("no_free_slot" if fits else "no_slot")
	return ""


## Puts a carried item on. Returns "" or why not.
static func wear(zone: Zone, e: Entity, item_id: String) -> String:
	var inv := e.get_part("Inventory") as Inventory
	if inv == null or not inv.items.has(item_id):
		return "not_carried"
	if inv.slot_of(item_id) != "":
		return "already_worn"
	var why: Array = []
	var slot := free_slot(zone, e, item_id, why)
	if slot == "":
		return str(why[0])
	if inv.wielded == item_id:
		inv.wielded = ""
	inv.worn[slot] = item_id
	return ""


## Takes a worn item off; it stays carried. Returns "" or why not.
static func take_off(e: Entity, item_id: String) -> String:
	var inv := e.get_part("Inventory") as Inventory
	var slot := inv.slot_of(item_id) if inv != null else ""
	if slot == "":
		return "not_worn"
	inv.worn.erase(slot)
	return ""


## The parts a worn item guards, given the slot it is in.
static func covered(zone: Zone, item_id: String, slot: String) -> Array:
	var item: Entity = zone.entities.get(item_id)
	var wear := item.get_part("Wearable") as Wearable if item != null else null
	if wear == null:
		return []
	return wear.covers if not wear.covers.is_empty() else [part_of_slot(slot)]


## Armour that worn things add to one part.
static func worn_av(zone: Zone, e: Entity, part_id: String) -> int:
	var inv := e.get_part("Inventory") as Inventory
	if inv == null or zone == null:
		return 0
	var total := 0
	for slot: String in inv.worn:
		var item_id := str(inv.worn[slot])
		if covered(zone, item_id, slot).has(part_id):
			total += (zone.entities[item_id].get_part("Wearable") as Wearable).av
	return total


## Drops what a lost part wore where the wearer stands. Returns the ids dropped.
static func drop_from(zone: Zone, e: Entity, part_id: String) -> PackedStringArray:
	var inv := e.get_part("Inventory") as Inventory
	var out := PackedStringArray()
	if inv == null:
		return out
	for slot: String in Body.SLOTS.get(part_id, []):
		if inv.worn.has(slot):
			var item_id := str(inv.worn[slot])
			inv.take_out(item_id)
			if zone.entities.has(item_id):
				(zone.entities[item_id] as Entity).pos = e.pos
			out.append(item_id)
	return out
