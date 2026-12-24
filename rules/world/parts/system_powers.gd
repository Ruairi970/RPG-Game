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
var mark_range := MARK_RANGE  # Rootbinder: +2 (mark_range tag)
var salvage_cost := 2  # Lampwright: 1 (salvage_cost tag)
var discharge_energy := 0  # Stormcaller: energy back from a lightning discharge you cause
var stored := 0  # Chain Guard: damage Hold has stopped since the last Counter
var waits: Dictionary = {}  # entity id -> turn it can be rooted again
var lamp := ""  # the Lampwright's lamp now standing, or ""
var lamp_count := 0
var level_seen := 0  # the hero level the maxima were last built for
const STORE_HOLDS := 2  # Counter's store holds at most this many full Holds


static func from_hero(hero: Hero, db: ContentDB) -> SystemPowers:
	var p := PartRegistry.create("SystemPowers") as SystemPowers
	p.refresh(hero, db)
	p.energy = p.max_energy
	return p


## Rebuilds the maxima, actions and passives from the hero (after a class or new points). Energy
## is only clamped, never topped up.
func refresh(hero: Hero, db: ContentDB) -> void:
	var d := hero.derived(db)
	max_energy = int(d["max_energy"])
	energy = mini(energy, max_energy)
	restored = int(d["restored"])
	max_cast = int(d["max_cast"])
	hold_value = int(d["hold"]) + hero.mod(db, "hold")
	mark_range = MARK_RANGE + hero.mod(db, "mark_range")
	salvage_cost = maxi(0, int(COSTS["salvage"]) + hero.mod(db, "salvage_cost"))
	discharge_energy = hero.mod(db, "discharge_energy")
	level_seen = hero.level
	verbs = PackedStringArray()
	for effect in hero.effects(db):
		if effect.begins_with("verb:") and not verbs.has(effect.substr(5)):
			verbs.append(effect.substr(5))


## The energy `kind` costs this hero.
func cost_of(kind: String) -> int:
	if kind == "salvage":
		return salvage_cost
	return int(COSTS.get(kind, ClassPowers.COSTS.get(kind, 0)))


func wants(event_id: StringName) -> bool:
	return event_id == &"before_action"


func handle(ev: GameEvent) -> void:
	var action: Dictionary = ev.data.get("action", {})
	var kind := str(action.get("type", ""))
	if not COSTS.has(kind) and not ClassPowers.COSTS.has(kind):
		return
	var why := check(ev.data["zone"], kind, str(action.get("target", "")), action)
	if why != "":
		ev.veto(why)


## "" when the power can be used now, else the reason it can't.
func check(zone: Zone, kind: String, target_id: String, action: Dictionary = {}) -> String:
	if not verbs.has(kind):
		return "not_learned"
	if ClassPowers.COSTS.has(kind):
		var why := ClassPowers.check(zone, entity, kind, action if not action.is_empty() else {"type": kind, "target": target_id})
		if why != "":
			return why
	var me := entity.pos
	var target: Entity = zone.entities.get(target_id)
	match kind:
		"mark":
			if target == null or target == entity or not target.has_part("Anatomy") or not zone.is_alive(target):
				return "no_target_there"
			if TileGrid.distance(me, target.pos) > mark_range or not zone.grid.can_see(me, target.pos):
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
	var cost := cost_of(kind)
	if cost > max_cast:
		return "too_costly_for_your_soul"
	if energy < cost:
		return "not_enough_energy"
	return ""


func spend(kind: String) -> void:
	energy -= cost_of(kind)


## Called when the hero's turn comes round: energy comes back once per turn.
func restore(at_tick: int) -> void:
	if restored_at != at_tick:
		restored_at = at_tick
		energy = mini(max_energy, energy + restored)


## The bonus the next hit on `target_id` would get, without spending it (for previews).
func peek_bonus(target_id: String) -> int:
	return (MARK_BONUS if marks.has(target_id) else 0) + (SCRAP_BONUS if scrap > 0 else 0)


## The bonus for the next hit on this target: a mark (+2, used up), then scrap (+2, one used).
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
	stored = mini(STORE_HOLDS * hold_value, stored + amount - left)
	hold = 0
	return left


func _wounded(e: Entity) -> bool:
	var body := (e.get_part("Anatomy") as Anatomy).body
	for part_id: String in body.parts:
		var bp: BodyPart = body.parts[part_id]
		if bp.hp < bp.max_hp:
			return true
	return false
