class_name Effects
extends Part
## What is happening to a creature after a blow (Caves of Qud's effects): bleeding from a
## part for some turns, a cleaved part's armour, dazed. Effects tick once at the start of each
## of its turns.

## [{"kind": "bleeding", "part": id, "turns": n, "by": entity id} | {"kind": "cleaved", "part": id}
##  | {"kind": "dazed"}], oldest first.
var list: Array = []
var ticked_at := -1  # the turn-start (in ticks) last ticked, so a turn ticks once


## The entity's Effects, added if it has none yet.
static func of(e: Entity) -> Effects:
	var fx := e.get_part("Effects") as Effects
	if fx == null:
		fx = e.add_part(PartRegistry.create("Effects")) as Effects
	return fx


func has(kind: String) -> bool:
	for fx: Dictionary in list:
		if str(fx["kind"]) == kind:
			return true
	return false


## Adds an effect; bleeding on a part already bleeding starts its count again.
func add(effect: Dictionary) -> void:
	if str(effect["kind"]) == "bleeding" or str(effect["kind"]) == "dazed":
		for fx: Dictionary in list:
			if str(fx["kind"]) == str(effect["kind"]) and str(fx.get("part", "")) == str(effect.get("part", "")):
				fx.merge(effect, true)
				return
	list.append(effect)


func remove(kind: String) -> void:
	list = list.filter(func(fx: Dictionary) -> bool: return str(fx["kind"]) != kind)


func count(kind: String, part: String) -> int:
	var n := 0
	for fx: Dictionary in list:
		if str(fx["kind"]) == kind and str(fx.get("part", "")) == part:
			n += 1
	return n


## Plain words, e.g. "Bleeding from the torso (2 turns)".
func describe() -> PackedStringArray:
	var out := PackedStringArray()
	for fx: Dictionary in list:
		match str(fx["kind"]):
			"bleeding":
				out.append("Bleeding from the %s (%d turns)." % [str(fx["part"]).replace("_", " "), int(fx["turns"])])
			"cleaved":
				out.append("Armour cleaved on the %s (-1 AV)." % str(fx["part"]).replace("_", " "))
			"dazed":
				out.append("Dazed: the next action takes twice as long.")
			"wet":
				out.append("Wet (%d turns): takes half heat; carries lightning." % int(fx["turns"]))
			"oily":
				out.append("Oily (%d turns): takes half again as much heat." % int(fx["turns"]))
			"bloody":
				out.append("Bloody (%d turns)." % int(fx["turns"]))
	return out
