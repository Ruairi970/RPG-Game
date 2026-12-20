class_name Attributes
extends RefCounted
## The five attributes, always in this order: Strength, Dexterity, Constitution,
## Ethera, Regeneration. Derived values are rebuilt from source, never accumulated,
## so switching forms or gear can never leave a stat, hp or energy behind.
## Numbers: docs/design/progression.md.

const ORDER: PackedStringArray = ["str", "dex", "con", "eth", "reg"]
const NAMES := {"str": "Strength", "dex": "Dexterity", "con": "Constitution", "eth": "Ethera", "reg": "Regeneration"}
const START := 4
const CREATION_POINTS := 5
const CREATION_MIN := 2  # at creation an attribute can drop to 2 for a point each (Qud's point-buy)
const CREATION_MAX := 8
const POINTS_PER_LEVEL := 2
const LAST_FREE_POINT_LEVEL := 5

## One-click allocations of the 5 creation points, by archetype.
const SUGGESTED := {
	"wildcaller": {"eth": 2, "reg": 2, "dex": 1},
	"breaker": {"str": 2, "con": 2, "dex": 1},
	"artificer": {"dex": 2, "eth": 2, "con": 1},
}


static func base() -> Dictionary:
	var out := {}
	for key in ORDER:
		out[key] = START
	return out


static func is_attr(key: String) -> bool:
	return ORDER.has(key)


static func total(values: Dictionary) -> int:
	var sum := 0
	for key in ORDER:
		sum += int(values.get(key, 0))
	return sum


## A growth vector [S, D, C, E, R] added once.
static func add_vector(values: Dictionary, vector: PackedInt32Array) -> void:
	for i in ORDER.size():
		values[ORDER[i]] = int(values.get(ORDER[i], 0)) + (vector[i] if i < vector.size() else 0)


## Everything combat and the sheet read. `bonus` is temporary (form, gear), applied
## before Body refinement. `cult` holds cultivation ranks: body, mind, soul, core.
static func derive(values: Dictionary, bonus: Dictionary = {}, cult: Dictionary = {}) -> Dictionary:
	var b := int(cult.get("body", 0))
	var m := int(cult.get("mind", 0))
	var u := int(cult.get("soul", 0))
	var raw := {}
	for key in ORDER:
		raw[key] = maxi(0, int(values.get(key, START)) + int(bonus.get(key, 0)))
	var s := int(floor(raw["str"] * (1.0 + 0.10 * b)))
	var d := int(floor(raw["dex"] * (1.0 + 0.10 * b)))
	var c := int(floor(raw["con"] * (1.0 + 0.10 * b)))
	var e: int = raw["eth"]
	var r: int = raw["reg"]
	var gathered := 3 + r / 2 + 2 * m
	var processed := 6 + 3 * u
	return {
		"str": s, "dex": d, "con": c, "eth": e, "reg": r,
		"torso": 6 + c / 2,
		"head": 3 + c / 4,
		"limb": 3 + c / 4,
		"strike": s / 2 + d / 6,
		"speed": 3 + d / 4,
		"hold": 2 + c / 4,
		"max_energy": 12 + 3 * e,
		"gathered": gathered,
		"processed": processed,
		"restored": mini(gathered, processed),
		"max_cast": 8 + 4 * u,
	}
