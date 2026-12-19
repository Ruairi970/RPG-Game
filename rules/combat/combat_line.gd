class_name CombatLine
extends RefCounted
## The side-view combat line: SLOT_COUNT slots, each with a front and a back depth.
## Every combatant and prop occupies exactly one (slot, depth) cell.

const SLOT_COUNT := 8
const FRONT := 0
const BACK := 1

var _cells: Dictionary = {}  # Vector2i(slot, depth) -> occupant id


static func in_bounds(slot: int, depth: int) -> bool:
	return slot >= 0 and slot < SLOT_COUNT and (depth == FRONT or depth == BACK)


func occupant(slot: int, depth: int) -> String:
	return _cells.get(Vector2i(slot, depth), "")


func is_free(slot: int, depth: int) -> bool:
	return in_bounds(slot, depth) and occupant(slot, depth) == ""


func place(occupant_id: String, slot: int, depth: int) -> bool:
	if not is_free(slot, depth):
		return false
	_cells[Vector2i(slot, depth)] = occupant_id
	return true


func remove(occupant_id: String) -> void:
	for cell: Vector2i in _cells.keys():
		if _cells[cell] == occupant_id:
			_cells.erase(cell)


func move(occupant_id: String, slot: int, depth: int) -> bool:
	if not is_free(slot, depth):
		return false
	remove(occupant_id)
	return place(occupant_id, slot, depth)


## What an attack aimed at a slot hits: the front occupant first, then the back.
func first_in_slot(slot: int) -> String:
	var front := occupant(slot, FRONT)
	return front if front != "" else occupant(slot, BACK)
