class_name Zone
extends RefCounted
## One map of the world: its grid, the entities on it, the world clock and an energy
## timeline (Caves of Qud's quickness and move speed, with no random jitter).
## The hero wins ties, then the order things arrived in.

const TICKS_PER_TURN := 1000
const TURNS_PER_DAY := 1440
const ACTION_COST := 1000
const STEP_COST_BASE := 100000

var id := ""
var grid: TileGrid
var entities: Dictionary = {}  # id -> Entity, insertion order
var hero_id := ""
var now := 0  # ticks
var next_at: Dictionary = {}  # entity id -> ticks
var arrival: Dictionary = {}  # entity id -> int
var deeds := DeedLog.new()
var marks: Dictionary = {}  # entity id -> true, set by the hero's mark power
var db: ContentDB  # for spawning drops; not saved
var _arrivals := 0


## The hero as an entity: the Hero's own body, quickness 25 x speed and fists that hit
## for the derived strike (PV 1, max 3). Critical condition guards the first killing blow.
static func hero_entity(hero: Hero, content: ContentDB, entity_id := "hero") -> Entity:
	var e := content.blueprints.spawn("survivor", entity_id)
	var d := hero.derived(content)
	(e.get_part("Anatomy") as Anatomy).body = hero.body
	(e.get_part("Speed") as Speed).quickness = 25 * int(d["speed"])
	var fists := PartRegistry.create("MeleeWeapon") as MeleeWeapon
	fists.name = "Fists"
	fists.damage = int(d["strike"])
	fists.pv = 1
	fists.max_pv = 3
	e.add_part(fists)
	e.add_part(PartRegistry.create("CriticalCondition"))
	return e


## Places an entity. Fails on a tile that blocks movement, or one a solid thing holds.
func add(e: Entity, at: Vector2i, is_hero := false) -> bool:
	if entities.has(e.id) or grid.blocks_move(at) or not grid.in_bounds(at):
		return false
	var physics := e.get_part("Physics") as Physics
	if physics != null and physics.solid and blocker(at) != "":
		return false
	e.pos = at
	entities[e.id] = e
	arrival[e.id] = _arrivals
	_arrivals += 1
	if is_hero:
		hero_id = e.id
	if _is_actor(e):
		next_at[e.id] = now
	plan_all()
	return true


func hero() -> Entity:
	return entities.get(hero_id)


## Entity ids on a tile, in insertion order.
func at(p: Vector2i) -> PackedStringArray:
	var out := PackedStringArray()
	for eid: String in entities:
		if (entities[eid] as Entity).pos == p:
			out.append(eid)
	return out


## The first solid entity on a tile, or "".
func blocker(p: Vector2i) -> String:
	for eid in at(p):
		var physics := (entities[eid] as Entity).get_part("Physics") as Physics
		if physics != null and physics.solid and _alive(entities[eid]):
			return eid
	return ""


## Alive entities that take turns: they have a body and a speed.
func actors() -> PackedStringArray:
	var out := PackedStringArray()
	for eid: String in entities:
		var e: Entity = entities[eid]
		if _is_actor(e) and _alive(e):
			out.append(eid)
	return out


## Ticks an action of `cost` takes: ceil(cost * 100 / quickness).
func delay(e: Entity, cost: int) -> int:
	var speed := e.get_part("Speed") as Speed
	var qn := maxi(1, speed.quickness if speed != null else 100)
	return int(ceil(float(cost) * 100.0 / qn))


## Ticks a step onto `to` takes: move speed, then terrain, then crippled legs.
func step_delay(e: Entity, to: Vector2i) -> int:
	var speed := e.get_part("Speed") as Speed
	var cost := STEP_COST_BASE / maxi(1, speed.move_speed if speed != null else 100)
	cost *= grid.enter_cost(to)
	var anatomy := e.get_part("Anatomy") as Anatomy
	if anatomy != null and anatomy.body.mobility_crippled():
		cost *= 2
	return delay(e, cost)


## Who acts now.
func current() -> String:
	var best := ""
	for eid in actors():
		if best == "" or _before(eid, int(next_at[eid]), best, int(next_at[best])):
			best = eid
	return best


## Who acts next, for the next `count` actions, if each takes a normal action.
func timeline(count := 6) -> PackedStringArray:
	var when := {}
	for eid in actors():
		when[eid] = int(next_at[eid])
	var out := PackedStringArray()
	for i in count:
		var best := ""
		for eid: String in when:
			if best == "" or _before(eid, int(when[eid]), best, int(when[best])):
				best = eid
		if best == "":
			break
		out.append(best)
		when[best] = int(when[best]) + delay(entities[best], ACTION_COST)
	return out


func minute_of_day() -> int:
	return (now / TICKS_PER_TURN) % TURNS_PER_DAY


## One hero action: step{to}, strike{target, part} or wait. Returns {"ok", "reason"}.
## Parts may veto it first through before_action; a veto spends no time.
func act(action: Dictionary) -> Dictionary:
	advance()
	var h := hero()
	if h == null or not _alive(h):
		return _fail("no_hero")
	if current() != hero_id:
		return _fail("not_your_turn")
	var ev := h.fire(GameEvent.new(&"before_action", {"action": action}))
	if ev.vetoed:
		return _fail(ev.reason)
	var cost := 0
	match str(action.get("type", "")):
		"step":
			var to: Vector2i = action.get("to", Vector2i(-1, -1))
			if not grid.can_step(h.pos, to) or blocker(to) != "":
				return _fail("blocked")
			cost = step_delay(h, to)
			h.pos = to
		"strike":
			var target: Entity = entities.get(str(action.get("target", "")))
			if target == null or target == h or not target.has_part("Anatomy") or not _alive(target):
				return _fail("no_target_there")
			if not TileGrid.is_adjacent(h.pos, target.pos):
				return _fail("out_of_reach")
			var bonus := 0
			if marks.has(target.id):
				marks.erase(target.id)
				bonus += 2
			var blow := Combat.strike(self, h, target, str(action.get("part", "torso")), bonus)
			deeds.record("hero_struck", turn(), {"actor": hero_id, "target": target.id, "target_kind": target.blueprint, "part": blow["part"], "pens": blow["pens"], "damage": blow["damage"], "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
			cost = delay(h, ACTION_COST)
		"wait":
			cost = delay(h, ACTION_COST)
		_:
			return _fail("unknown_action")
	next_at[hero_id] = int(next_at[hero_id]) + cost
	_replan_harmless()
	advance()
	return {"ok": true, "reason": ""}


func turn() -> int:
	return now / TICKS_PER_TURN


## Damage to a part, after the victim's parts had their say (critical condition).
## Being hurt sets the victim's feeling for the attacker to -100. Death drops its items.
func hurt(victim: Entity, part: String, amount: int, attacker: Entity) -> void:
	var anatomy := victim.get_part("Anatomy") as Anatomy
	var brain := victim.get_part("Brain") as Brain
	if brain != null and attacker != null and attacker != victim:
		brain.feelings[attacker.id] = -100
	var ev := victim.fire(GameEvent.new(&"before_damage", {"part": part, "amount": amount}))
	if ev.vetoed:
		if ev.reason == CriticalCondition.WOUND:
			deeds.record("critical", turn(), {"actor": victim.id, "part": part, "credit": DeedLog.CREDIT_NONE})
		return
	var was_alive := not anatomy.body.is_dead()
	anatomy.body.take_damage(part, amount)
	if was_alive and anatomy.body.is_dead():
		_on_killed(victim, attacker)


func intent_of(eid: String) -> Dictionary:
	var e: Entity = entities.get(eid)
	if e == null:
		return {}
	var brain := e.get_part("Brain") as Brain
	return brain.intent if brain != null else {}


## Plain words for a shown intent.
func describe_intent(eid: String) -> String:
	var it := intent_of(eid)
	match str(it.get("kind", "")):
		"melee":
			var target := str(it["target"])
			var whose := "your" if target == hero_id else "%s's" % name_of(target)
			return "Hits %s %s for %d if still beside it; otherwise follows." % [whose, str(it["part"]).replace("_", " "), int(it["damage"])]
		"move":
			if bool(it.get("lured", false)):
				return "Moves toward the noise."
			var target := str(it.get("target", ""))
			return "Moves toward %s." % ("you" if target == hero_id else name_of(target))
		"flee":
			return "Flees toward home."
	return "Waits."


func name_of(eid: String) -> String:
	var e: Entity = entities.get(eid)
	if e == null:
		return eid
	var render := e.get_part("Render") as Render
	return render.name if render != null and render.name != "" else eid


## Shows every creature's next action. Call after changing a creature by hand.
func plan_all() -> void:
	for eid in actors():
		if eid != hero_id:
			_plan(entities[eid])


## Runs everyone due before the hero: each does its shown intent, then shows the next.
func advance() -> void:
	var guard := 0
	while guard < 10000:
		guard += 1
		if hero() == null or not _alive(hero()):
			return
		var next_id := current()
		if next_id == "":
			return
		now = maxi(now, int(next_at[next_id]))
		if next_id == hero_id:
			return
		var e: Entity = entities[next_id]
		next_at[next_id] = int(next_at[next_id]) + _execute(e)
		if _alive(e):
			_plan(e)


## Does the creature's shown intent. Returns the ticks it took.
func _execute(e: Entity) -> int:
	var brain := e.get_part("Brain") as Brain
	var it: Dictionary = brain.intent if brain != null else {}
	match str(it.get("kind", "")):
		"melee":
			var target: Entity = entities.get(str(it["target"]))
			if target != null and _alive(target) and TileGrid.is_adjacent(e.pos, target.pos):
				brain.attacks_made += 1
				var blow := Combat.strike(self, e, target, str(it["part"]), 0)
				deeds.record("enemy_struck", turn(), {"actor": e.id, "target": target.id, "target_kind": target.blueprint, "part": blow["part"], "pens": blow["pens"], "damage": blow["damage"], "credit": DeedLog.CREDIT_NONE})
			elif target != null:
				return _step_toward(e, target.pos)
		"move", "flee":
			var step: Vector2i = it.get("step", e.pos)
			if step != e.pos and grid.can_step(e.pos, step) and blocker(step) == "":
				var cost := step_delay(e, step)
				e.pos = step
				return cost
	return delay(e, ACTION_COST)


## Shows this creature's next action: strike the nearest hostile beside it, else go to it.
func _plan(e: Entity) -> void:
	var brain := e.get_part("Brain") as Brain
	if brain == null:
		return
	var target := _nearest_hostile(e)
	if target == null:
		brain.intent = {"kind": "wait"}
		return
	if TileGrid.is_adjacent(e.pos, target.pos):
		var part := "torso"
		if not brain.aim_parts.is_empty():
			part = brain.aim_parts[brain.attacks_made % brain.aim_parts.size()]
			var aimed := (target.get_part("Anatomy") as Anatomy).body.part(part)
			if aimed == null or aimed.is_crippled():
				part = "torso"
		var blow := Combat.preview(e, target, part)
		brain.intent = {"kind": "melee", "target": target.id, "part": blow["part"], "damage": blow["damage"]}
	else:
		brain.intent = {"kind": "move", "target": target.id, "goal": target.pos, "lured": false, "step": _next_step(e, target.pos)}


## Moves and waits are harmless, so they follow the hero at once; attacks stay as shown.
func _replan_harmless() -> void:
	for eid in actors():
		if eid != hero_id and str(intent_of(eid).get("kind", "")) != "melee":
			_plan(entities[eid])


## The nearest hostile actor in sight: by distance, then insertion order.
func _nearest_hostile(e: Entity) -> Entity:
	var best: Entity = null
	for eid in actors():
		var other: Entity = entities[eid]
		if other == e or not Factions.hostile(self, e, other) or not grid.can_see(e.pos, other.pos):
			continue
		if best == null or TileGrid.distance(e.pos, other.pos) < TileGrid.distance(e.pos, best.pos):
			best = other
	return best


func _next_step(e: Entity, goal: Vector2i) -> Vector2i:
	var occupied := {}
	for eid: String in entities:
		var other: Entity = entities[eid]
		if other != e and blocker(other.pos) != "":
			occupied[other.pos] = true
	var steps := grid.path(e.pos, goal, occupied, occupied.has(goal))
	return steps[0] if not steps.is_empty() else e.pos


func _step_toward(e: Entity, goal: Vector2i) -> int:
	if TileGrid.is_adjacent(e.pos, goal) and blocker(goal) != "":
		return delay(e, ACTION_COST)
	var step := _next_step(e, goal)
	if step != e.pos and blocker(step) == "":
		var cost := step_delay(e, step)
		e.pos = step
		return cost
	return delay(e, ACTION_COST)


func _on_killed(victim: Entity, killer: Entity) -> void:
	var by := killer.id if killer != null else ""
	deeds.record("killed", turn(), {"actor": by, "target": victim.id, "target_kind": victim.blueprint, "credit": DeedLog.CREDIT_PLAYER if by == hero_id else DeedLog.CREDIT_NONE})
	var inv := victim.get_part("Inventory") as Inventory
	if inv == null or db == null:
		return
	var i := 0
	for item_id in inv.items:
		var item := db.blueprints.spawn(item_id, "%s_drop_%d" % [victim.id, i])
		if item != null:
			item.pos = victim.pos
			entities[item.id] = item
			arrival[item.id] = _arrivals
			_arrivals += 1
		i += 1
	inv.items = PackedStringArray()


func to_dict() -> Dictionary:
	var ents: Array = []
	for eid: String in entities:
		ents.append((entities[eid] as Entity).to_dict())
	return {
		"id": id,
		"rows": Array(grid.to_rows()),
		"hero_id": hero_id,
		"now": now,
		"entities": ents,
		"next_at": next_at.duplicate(),
		"arrival": arrival.duplicate(),
		"arrivals": _arrivals,
		"marks": marks.duplicate(),
		"deeds": deeds.to_dict(),
	}


static func from_dict(d: Dictionary, content: ContentDB) -> Zone:
	var z := Zone.new()
	z.db = content
	z.id = str(d.get("id", ""))
	z.grid = TileGrid.from_layout(PackedStringArray(d.get("rows", [])))
	z.hero_id = str(d.get("hero_id", ""))
	z.now = int(d.get("now", 0))
	for ed: Dictionary in d.get("entities", []):
		var e := Entity.from_dict(JsonUtil.decode(ed))
		z.entities[e.id] = e
	for key: String in d.get("next_at", {}):
		z.next_at[key] = int(d["next_at"][key])
	for key: String in d.get("arrival", {}):
		z.arrival[key] = int(d["arrival"][key])
	z._arrivals = int(d.get("arrivals", z.arrival.size()))
	z.marks = JsonUtil.decode(d.get("marks", {}))
	z.deeds = DeedLog.from_dict(d.get("deeds", {}))
	return z


func _is_actor(e: Entity) -> bool:
	return e.has_part("Anatomy") and e.has_part("Speed")


func _alive(e: Entity) -> bool:
	var anatomy := e.get_part("Anatomy") as Anatomy
	return anatomy == null or not anatomy.body.is_dead()


## a acts before b: earlier time, then the hero, then earlier arrival.
func _before(a: String, a_at: int, b: String, b_at: int) -> bool:
	if a_at != b_at:
		return a_at < b_at
	if (a == hero_id) != (b == hero_id):
		return a == hero_id
	return int(arrival[a]) < int(arrival[b])


func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
