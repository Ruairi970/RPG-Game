class_name Inventory
extends Part
## Entity ids carried, in pick-up order.

var items: PackedStringArray = []
var wielded := ""  # the carried item held as a weapon, or ""
var worn: Dictionary = {}  # equipment slot -> carried item id (a worn item is still carried)


## Takes an item out: it is no longer carried, held or worn. Returns false if it wasn't carried.
func take_out(item_id: String) -> bool:
	var at := items.find(item_id)
	if at < 0:
		return false
	items.remove_at(at)
	if wielded == item_id:
		wielded = ""
	for slot: String in worn.keys():
		if str(worn[slot]) == item_id:
			worn.erase(slot)
	return true


## The slot an item is worn in, or "".
func slot_of(item_id: String) -> String:
	for slot: String in worn:
		if str(worn[slot]) == item_id:
			return slot
	return ""
