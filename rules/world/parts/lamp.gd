class_name Lamp
extends Part
## A Lampwright's lamp (Q8.1): lights the tiles around it (its LightSource), and every PULSE turns
## either burns the nearest creature hostile to its owner within REACH for 1, or mends its owner's
## worst wound by 1 if the owner is within REACH, taking turns. Gone after TURNS.

const TURNS := 60
const PULSE := 5
const REACH := 3

var owner := ""
var until := 0
var pulses := 0
var last_pulse := -1


func wants(event_id: StringName) -> bool:
	return event_id == &"turn_tick"


func handle(ev: GameEvent) -> void:
	var zone: Zone = ev.data["zone"]
	var t := int(ev.data["turn"])
	if t >= until:
		zone.remove_entity(entity.id)
		return
	if last_pulse < 0:
		last_pulse = t
	while t - last_pulse >= PULSE:
		last_pulse += PULSE
		_pulse(zone)


func _pulse(zone: Zone) -> void:
	var who: Entity = zone.entities.get(owner)
	pulses += 1
	if pulses % 2 == 1:
		var best: Entity = null
		for e: Entity in zone.entities.values():
			if e == who or not e.has_part("Anatomy") or e.pos == Zone.CARRIED or not zone.is_alive(e):
				continue
			if who == null or not Factions.hostile(zone, e, who):
				continue
			var d := TileGrid.distance(entity.pos, e.pos)
			if d <= REACH and (best == null or d < TileGrid.distance(entity.pos, best.pos)):
				best = e
		if best != null:
			var was := zone.means
			zone.means = "power:lamp"
			zone.hurt(best, "torso", 1, who)
			zone.means = was
	elif who != null and zone.is_alive(who) and TileGrid.distance(entity.pos, who.pos) <= REACH:
		var body := (who.get_part("Anatomy") as Anatomy).body
		var worst: BodyPart = null
		for part_id: String in body.parts:
			var bp: BodyPart = body.parts[part_id]
			if bp.hp < bp.max_hp and (worst == null or bp.max_hp - bp.hp > worst.max_hp - worst.hp):
				worst = bp
		if worst != null:
			worst.hp = mini(worst.max_hp, worst.hp + 1)
