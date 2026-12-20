class_name Body
extends RefCounted
## A body made of parts. Damage is aimed at a part; losing a vital part kills.

var parts: Dictionary = {}  # id -> BodyPart, insertion order is stable
var severed: PackedStringArray = []  # limbs taken off, in the order lost (Caves of Qud severing)

## Equipment slots each body part carries (Qud's anatomy). Both legs share the feet slot.
## Parts not listed (a hound's legs, a seal's flippers) carry none.
const SLOTS := {
	"head": ["head", "face"], "torso": ["body", "back"],
	"arm_l": ["arm_l", "hand_l"], "arm_r": ["arm_r", "hand_r"],
	"leg_l": ["feet"], "leg_r": ["feet"],
}


static func humanoid(torso_hp: int = 8, limb_hp: int = 4, head_hp: int = 4) -> Body:
	var body := Body.new()
	body.add_part(BodyPart.new("head", head_hp, true))
	body.add_part(BodyPart.new("torso", torso_hp, true))
	for limb in ["arm_l", "arm_r", "leg_l", "leg_r"]:
		body.add_part(BodyPart.new(limb, limb_hp))
	return body


## Builds a body from an anatomy shape. sizes: "torso", "limb", "head" hit points.
static func from_shape(shape: String, sizes: Dictionary) -> Body:
	var torso := int(sizes.get("torso", 8))
	var limb := int(sizes.get("limb", 4))
	var head := int(sizes.get("head", 4))
	if shape == "humanoid":
		return humanoid(torso, limb, head)
	var body := Body.new()
	body.add_part(BodyPart.new("head", head, true))
	body.add_part(BodyPart.new("torso", torso, true))
	var limbs: Array = []
	match shape:
		"quadruped":
			limbs = ["leg_fl", "leg_fr", "leg_bl", "leg_br"]
		"pinniped":
			limbs = ["flipper_l", "flipper_r", "tail"]
		_:
			push_error("unknown body shape %s" % shape)
	for limb_id: String in limbs:
		body.add_part(BodyPart.new(limb_id, limb))
	return body


static func single(part_id: String, hp_value: int) -> Body:
	var body := Body.new()
	body.add_part(BodyPart.new(part_id, hp_value, true))
	return body


func add_part(part: BodyPart) -> void:
	parts[part.id] = part


func has_part(part_id: String) -> bool:
	return parts.has(part_id)


func part(part_id: String) -> BodyPart:
	return parts.get(part_id)


## The equipment slots a part carries.
func slots_of(part_id: String) -> PackedStringArray:
	return PackedStringArray(SLOTS.get(part_id, []))


## Every slot on the parts this body still has, without repeats, in part order.
func slots() -> PackedStringArray:
	var out := PackedStringArray()
	for part_id: String in parts:
		if severed.has(part_id):
			continue
		for slot in slots_of(part_id):
			if not out.has(slot):
				out.append(slot)
	return out


## The part an attack lands on when the aimed part does not exist on this body.
func default_target() -> String:
	if parts.has("torso"):
		return "torso"
	return str(parts.keys()[0])


## Applies damage and returns the part id actually hit.
func take_damage(part_id: String, amount: int) -> String:
	var target_id := part_id if parts.has(part_id) else default_target()
	var target: BodyPart = parts[target_id]
	target.hp = maxi(0, target.hp - amount)
	if target.is_crippled() and not target.wounds.has("crippled"):
		target.wounds.append("crippled")
	return target_id


func is_dead() -> bool:
	for part_id: String in parts:
		var p: BodyPart = parts[part_id]
		if p.vital and p.is_crippled():
			return true
	return false


func can_walk() -> bool:
	var legs := 0
	var working := 0
	for part_id: String in severed:
		if part_id.begins_with("leg") or part_id.begins_with("flipper"):
			legs += 1
	for part_id: String in parts:
		if part_id.begins_with("leg") or part_id.begins_with("flipper"):
			legs += 1
			if not (parts[part_id] as BodyPart).is_crippled():
				working += 1
	return legs == 0 or working > 0


## True when any leg or flipper is crippled: every step then costs double.
func mobility_crippled() -> bool:
	for part_id: String in severed:
		if part_id.begins_with("leg") or part_id.begins_with("flipper"):
			return true
	for part_id: String in parts:
		if (part_id.begins_with("leg") or part_id.begins_with("flipper")) and (parts[part_id] as BodyPart).is_crippled():
			return true
	return false


func to_dict() -> Dictionary:
	var out: Array = []
	for part_id: String in parts:
		out.append((parts[part_id] as BodyPart).to_dict())
	return {"parts": out, "severed": Array(severed)}


static func from_dict(data: Dictionary) -> Body:
	var body := Body.new()
	for part_data: Dictionary in data.get("parts", []):
		body.add_part(BodyPart.from_dict(part_data))
	body.severed = PackedStringArray(data.get("severed", []))
	return body


## Takes a limb off. Never a vital part. Returns false if it can't.
func sever(part_id: String) -> bool:
	var p: BodyPart = parts.get(part_id)
	if p == null or p.vital:
		return false
	parts.erase(part_id)
	severed.append(part_id)
	return true


## The arm that holds a wielded item: the right, else the left, else "".
func wield_hand() -> String:
	if parts.has("arm_r"):
		return "arm_r"
	return "arm_l" if parts.has("arm_l") else ""


const LIMB_WORDS := {"arm_l": "left arm", "arm_r": "right arm", "leg_l": "left leg", "leg_r": "right leg",
	"leg_fl": "front left leg", "leg_fr": "front right leg", "leg_bl": "back left leg", "leg_br": "back right leg",
	"flipper_l": "left flipper", "flipper_r": "right flipper", "tail": "tail"}
