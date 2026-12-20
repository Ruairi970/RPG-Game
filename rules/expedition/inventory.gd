class_name Inventory
extends RefCounted
## A Darkest Dungeon style pack: a fixed number of slots, each holding one stack of
## one item up to that item's stack limit. Provisions and loot compete for space.

const SLOTS := 8
const SALVAGE := "salvage"
const TORCH := "torch"
const BANDAGE := "bandage"
const NOISEMAKER := "noisemaker"
const CROWBAR := "crowbar"
const TONIC := "tonic"
const STACK := {SALVAGE: 5, TORCH: 4, BANDAGE: 3, NOISEMAKER: 3, CROWBAR: 2, TONIC: 2}
const NAMES := {
	SALVAGE: "Salvage", TORCH: "Torch", BANDAGE: "Bandage", NOISEMAKER: "Noisemaker",
	CROWBAR: "Crowbar", TONIC: "Static tonic",
}

var slots: Array = []  # [{"item": String, "n": int}], in pack order
var capacity := SLOTS


static func stack_of(item: String) -> int:
	return int(STACK.get(item, 1))


## Adds as much as fits, topping up existing stacks first. Returns what did not fit.
func add(item: String, amount: int) -> int:
	var left := amount
	for slot: Dictionary in slots:
		if left <= 0:
			break
		if slot["item"] == item:
			var space: int = stack_of(item) - int(slot["n"])
			var put := mini(space, left)
			slot["n"] = int(slot["n"]) + put
			left -= put
	while left > 0 and slots.size() < capacity:
		var put := mini(stack_of(item), left)
		slots.append({"item": item, "n": put})
		left -= put
	return left


## How many more of this item would fit right now.
func room_for(item: String) -> int:
	var space := (capacity - slots.size()) * stack_of(item)
	for slot: Dictionary in slots:
		if slot["item"] == item:
			space += stack_of(item) - int(slot["n"])
	return space


func count(item: String) -> int:
	var total := 0
	for slot: Dictionary in slots:
		if slot["item"] == item:
			total += int(slot["n"])
	return total


## Removes from the last stacks first. Returns false (and removes nothing) if short.
func remove(item: String, amount: int = 1) -> bool:
	if count(item) < amount:
		return false
	var left := amount
	for i in range(slots.size() - 1, -1, -1):
		if left <= 0:
			break
		var slot: Dictionary = slots[i]
		if slot["item"] != item:
			continue
		var take := mini(int(slot["n"]), left)
		slot["n"] = int(slot["n"]) - take
		left -= take
		if int(slot["n"]) <= 0:
			slots.remove_at(i)
	return true


## Throws out a whole stack to make room. Returns it, or {} if there is no such slot.
func drop_slot(index: int) -> Dictionary:
	if index < 0 or index >= slots.size():
		return {}
	var slot: Dictionary = slots[index]
	slots.remove_at(index)
	return slot


func is_full() -> bool:
	return slots.size() >= capacity


func to_dict() -> Dictionary:
	return {"slots": slots.duplicate(true)}


static func from_dict(data: Dictionary) -> Inventory:
	var inv := Inventory.new()
	for slot: Dictionary in data.get("slots", []):
		inv.slots.append({"item": str(slot["item"]), "n": int(slot["n"])})
	return inv
