class_name BodyPart
extends RefCounted
## One part of a body (head, torso, a limb, or a part a mutation adds).
## Wounds live on parts, as in Cataclysm: DDA and Caves of Qud.

var id: String
var max_hp: int
var hp: int
var vital: bool
var wounds: PackedStringArray = []


func _init(part_id: String = "", part_max_hp: int = 1, is_vital: bool = false) -> void:
	id = part_id
	max_hp = part_max_hp
	hp = part_max_hp
	vital = is_vital


func is_crippled() -> bool:
	return hp <= 0


func to_dict() -> Dictionary:
	return {"id": id, "max_hp": max_hp, "hp": hp, "vital": vital, "wounds": Array(wounds)}


static func from_dict(data: Dictionary) -> BodyPart:
	var part := BodyPart.new(str(data["id"]), int(data["max_hp"]), bool(data["vital"]))
	part.hp = int(data["hp"])
	part.wounds = PackedStringArray(data.get("wounds", []))
	return part
