class_name ClassPowers
extends RefCounted
## The class actions on the grid (Q8.1, docs/superpowers/specs/2026-12-24-q8-classes-design.md).
## Each costs energy from SystemPowers, is refused in before_action with a reason (a refusal costs
## no time), and records a deed. Passives are effect tags on the class that other systems read.

const COSTS := {"root": 5, "detonate": 6, "counter": 2, "flurry": 4, "lamp": 6, "burning_glass": 5}
const ROOT_WAIT := 20  # turns before the same creature can be rooted again
const DETONATE_DAMAGE := 3
const SPLASH_DAMAGE := 1
const GLASS_RANGE := 5
const LAMP_BLUEPRINT := "class_lamp"


## "" when the action can be used now, else the reason. Energy and learning are checked by
## SystemPowers.check, which calls this for class actions.
static func check(zone: Zone, h: Entity, kind: String, action: Dictionary) -> String:
	var powers := h.get_part("SystemPowers") as SystemPowers
	var target: Entity = zone.entities.get(str(action.get("target", "")))
	match kind:
		"root", "detonate":
			if not _creature(zone, h, target):
				return "no_target_there"
			if TileGrid.distance(h.pos, target.pos) > powers.mark_range or not zone.grid.can_see(h.pos, target.pos):
				return "not_in_sight"
			if kind == "root" and int(powers.waits.get(target.id, -1)) > zone.turn():
				return "rooted_recently"
			if kind == "detonate" and not powers.marks.has(target.id):
				return "no_mark"
		"counter", "flurry":
			if not _creature(zone, h, target):
				return "no_target_there"
			if not TileGrid.is_adjacent(h.pos, target.pos):
				return "out_of_reach"
			if kind == "flurry" and not exposed(zone, h, target):
				return "not_exposed"
		"lamp":
			if lamp_tile(zone, h) == Zone.NO_LURE:
				return "no_room"
		"burning_glass":
			var to: Vector2i = action.get("to", Vector2i(-1, -1))
			if not zone.grid.in_bounds(to) or TileGrid.distance(h.pos, to) > GLASS_RANGE or not zone.grid.can_see(h.pos, to):
				return "not_in_sight"
			if Light.phase(zone.minute_of_day()) != "day" and not Light.is_lit(zone, h.pos):
				return "no_light"
	return ""


static func use(zone: Zone, h: Entity, action: Dictionary) -> void:
	var kind := str(action["type"])
	var powers := h.get_part("SystemPowers") as SystemPowers
	powers.spend(kind)
	var target: Entity = zone.entities.get(str(action.get("target", "")))
	var fields := {"actor": zone.hero_id, "target": target.id if target != null else str(action.get("to", "")), "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"}
	match kind:
		"root":
			powers.waits[target.id] = zone.turn() + ROOT_WAIT
			zone.next_at[target.id] = int(zone.next_at[target.id]) + zone.delay(target, Zone.ACTION_COST)
			zone.deeds.record("rooted", zone.turn(), fields)
		"detonate":
			powers.marks.erase(target.id)
			var beside := splash(zone, h, target)
			var was := zone.means
			zone.means = "power:detonate"
			zone.hurt(target, "torso", DETONATE_DAMAGE, h)
			for e in beside:
				zone.hurt(e, "torso", SPLASH_DAMAGE, h)
			zone.means = was
			zone.deeds.record("detonated", zone.turn(), fields)
		"counter":
			var stored := powers.stored
			powers.stored = 0
			var was := zone.means
			zone.means = "power:counter"
			Combat.strike(zone, h, target, "torso", stored)  # the store rides on a blow that gets through
			zone.means = was
			fields["stored"] = stored
			zone.deeds.record("countered", zone.turn(), fields)
		"flurry":
			for i in 2:
				if zone.is_alive(target):
					var blow := Combat.strike(zone, h, target, "torso", 0)
					zone.deeds.record("hero_struck", zone.turn(), {"actor": zone.hero_id, "target": target.id, "target_kind": target.blueprint, "part": blow["part"], "pens": blow["pens"], "damage": blow["damage"], "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
		"lamp":
			if powers.lamp != "" and zone.entities.has(powers.lamp):
				zone.remove_entity(powers.lamp)
				fields["replaced"] = true
			var at := lamp_tile(zone, h)
			powers.lamp_count += 1
			var lamp := zone.db.blueprints.spawn(LAMP_BLUEPRINT, "%s_lamp_%d" % [zone.hero_id, powers.lamp_count])
			(lamp.get_part("Lamp") as Lamp).until = zone.turn() + Lamp.TURNS
			(lamp.get_part("Lamp") as Lamp).owner = zone.hero_id
			(lamp.get_part("LightSource") as LightSource).lit = true
			zone.add(lamp, at)
			powers.lamp = lamp.id
			fields["target"] = str(at)
			zone.deeds.record("lamp_set", zone.turn(), fields)
		"burning_glass":
			Fire.apply(zone, action["to"], Fire.TORCH_HEAT, h.id)
			zone.deeds.record("set_alight", zone.turn(), fields)


## Who a Detonate on `target` would splash: every creature beside it but the hero.
static func splash(zone: Zone, h: Entity, target: Entity) -> Array[Entity]:
	var out: Array[Entity] = []
	for e: Entity in zone.entities.values():
		if e != target and _creature(zone, h, e) and TileGrid.is_adjacent(e.pos, target.pos):
			out.append(e)
	return out


## A living creature other than `h`, standing somewhere.
static func _creature(zone: Zone, h: Entity, e: Entity) -> bool:
	return e != null and e != h and e.has_part("Anatomy") and e.pos != Zone.CARRIED and zone.is_alive(e)


## Open to a duelist: the conditions a crit shows (unaware of you, or flanked), or dazed.
static func exposed(zone: Zone, attacker: Entity, victim: Entity) -> bool:
	if Combat.crit_reason(zone, attacker, victim) != "":
		return true
	var fx := victim.get_part("Effects") as Effects
	return fx != null and fx.has("dazed")


## The first free tile beside the hero, in a fixed order, or NO_LURE.
static func lamp_tile(zone: Zone, h: Entity) -> Vector2i:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
		var p: Vector2i = h.pos + d
		if zone.grid.in_bounds(p) and zone.grid.can_step(h.pos, p) and zone.blocker(p) == "":
			return p
	return Zone.NO_LURE
