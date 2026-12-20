class_name SystemPowers
extends Part
## The hero's System energy and archetype actions: mark (Wildcaller), hold (Breaker) and
## salvage (Artificer). Checks run in before_action, so a refused power costs no time.

const COSTS := {"mark": 4, "hold": 3, "salvage": 2}
const MARK_RANGE := 6
const MARK_BONUS := 2
const SCRAP_BONUS := 2

var energy := 0
var max_energy := 0
var restored := 0
var max_cast := 8
var hold_value := 2
var verbs: PackedStringArray = []
var marks: Dictionary = {}  # entity id -> true; the next hit on it does +2
var scrap := 0
var salvaged: Dictionary = {}  # entity id -> true
var hold := 0
var restored_at := -1  # the hero tick energy last came back at


static func from_hero(hero: Hero, db: ContentDB) -> SystemPowers:
	var p := PartRegistry.create("SystemPowers") as SystemPowers
	var d := hero.derived(db)
	p.max_energy = int(d["max_energy"])
	p.energy = p.max_energy
	p.restored = int(d["restored"])
	p.max_cast = int(d["max_cast"])
	p.hold_value = int(d["hold"])
	for effect in hero.effects(db):
		if effect.begins_with("verb:"):
			p.verbs.append(effect.substr(5))
	return p


func wants(event_id: StringName) -> bool:
	return event_id == &"before_action"


func handle(ev: GameEvent) -> void:
	var action: Dictionary = ev.data.get("action", {})
	var kind := str(action.get("type", ""))
	if not COSTS.has(kind):
		return
	var why := check(ev.data["zone"], kind, str(action.get("target", "")))
	if why != "":
		ev.veto(why)


## "" when the power can be used now, else the reason it can't.
func check(zone: Zone, kind: String, target_id: String) -> String:
	if not verbs.has(kind):
		return "not_learned"
	var me := entity.pos
	var target: Entity = zone.entities.get(target_id)
	match kind:
		"mark":
			if target == null or target == entity or not target.has_part("Anatomy") or not zone.is_alive(target):
				return "no_target_there"
			if TileGrid.distance(me, target.pos) > MARK_RANGE or not zone.grid.can_see(me, target.pos):
				return "not_in_sight"
		"salvage":
			if target == null or target == entity or target.pos == Zone.CARRIED:
				return "nothing_to_salvage"
			if target.has_part("Anatomy") and (not zone.is_alive(target) or not _wounded(target)):
				return "nothing_to_salvage"
			if not TileGrid.is_adjacent(me, target.pos):
				return "out_of_reach"
			if salvaged.has(target_id):
				return "already_salvaged"
	var cost := int(COSTS[kind])
	if cost > max_cast:
		return "too_costly_for_your_soul"
	if energy < cost:
		return "not_enough_energy"
	return ""


func spend(kind: String) -> void:
	energy -= int(COSTS[kind])


## Called when the hero's turn comes round: energy comes back once per turn.
func restore(at_tick: int) -> void:
	if restored_at != at_tick:
		restored_at = at_tick
		energy = mini(max_energy, energy + restored)


## The bonus for the next hit on this target: a mark (+2, used up), then scrap (+2, one used).
## The bonus the next hit on `target_id` would get, without spending it (for previews).
func peek_bonus(target_id: String) -> int:
	return (MARK_BONUS if marks.has(target_id) else 0) + (SCRAP_BONUS if scrap > 0 else 0)


func take_bonus(target_id: String) -> int:
	var bonus := 0
	if marks.has(target_id):
		marks.erase(target_id)
		bonus += MARK_BONUS
	if scrap > 0:
		scrap -= 1
		bonus += SCRAP_BONUS
	return bonus


## A held blow loses hold_value; the hold is then gone.
func absorb(amount: int) -> int:
	if hold <= 0:
		return amount
	var left := maxi(0, amount - hold)
	hold = 0
	return left


func _wounded(e: Entity) -> bool:
	var body := (e.get_part("Anatomy") as Anatomy).body
	for part_id: String in body.parts:
		var bp: BodyPart = body.parts[part_id]
		if bp.hp < bp.max_hp:
			return true
	return false
