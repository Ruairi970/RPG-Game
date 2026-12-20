class_name CriticalCondition
extends Part
## The hero's last stand: the first blow that would destroy a vital part leaves it at 1 hp
## with the "critical" wound instead. The next such blow kills.

const WOUND := "critical"


func wants(event_id: StringName) -> bool:
	return event_id == &"before_damage"


func handle(ev: GameEvent) -> void:
	var body := (entity.get_part("Anatomy") as Anatomy).body
	var part := body.part(str(ev.data["part"]))
	var amount := int(ev.data["amount"])
	if part == null or not part.vital or amount <= 0 or part.hp - amount > 0 or is_critical(entity):
		return
	part.hp = 1
	part.wounds.append(WOUND)
	ev.veto(WOUND)


static func is_critical(e: Entity) -> bool:
	var anatomy := e.get_part("Anatomy") as Anatomy
	if anatomy == null:
		return false
	for part_id: String in anatomy.body.parts:
		if (anatomy.body.parts[part_id] as BodyPart).wounds.has(WOUND):
			return true
	return false
