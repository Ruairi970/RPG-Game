class_name Entity
extends RefCounted
## Anything in the world: a person, a beast, a rock. A bag of parts that talk through
## events, built from a blueprint (Caves of Qud's model). Never a Node.

var id: String
var blueprint: String
var pos := Vector2i(-1, -1)
var parts: Array[Part] = []


func _init(entity_id: String = "", blueprint_id: String = "") -> void:
	id = entity_id
	blueprint = blueprint_id


func add_part(p: Part) -> Part:
	p.entity = self
	parts.append(p)
	return p


func get_part(type_name: String) -> Part:
	for p in parts:
		if p.type == type_name:
			return p
	return null


func has_part(type_name: String) -> bool:
	return get_part(type_name) != null


## Parts see the event in insertion order; the first veto stops it.
func fire(ev: GameEvent) -> GameEvent:
	for p in parts:
		if p.wants(ev.id):
			p.handle(ev)
			if ev.vetoed:
				break
	return ev


func to_dict() -> Dictionary:
	var out: Array = []
	for p in parts:
		out.append(p.to_dict())
	return {"id": id, "blueprint": blueprint, "pos": [pos.x, pos.y], "parts": out}


static func from_dict(d: Dictionary) -> Entity:
	var e := Entity.new(str(d["id"]), str(d.get("blueprint", "")))
	var p_xy: Array = d.get("pos", [-1, -1])
	e.pos = Vector2i(int(p_xy[0]), int(p_xy[1]))
	for pd: Dictionary in d.get("parts", []):
		var p := PartRegistry.create(str(pd["type"]))
		if p == null:
			push_error("unknown part type %s" % pd["type"])
			continue
		p.load_dict(pd)
		e.add_part(p)
	return e
