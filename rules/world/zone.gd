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
var _arrivals := 0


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


## One hero action: step{to} or wait. Returns {"ok", "reason"}.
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
		"wait":
			cost = delay(h, ACTION_COST)
		_:
			return _fail("unknown_action")
	next_at[hero_id] = int(next_at[hero_id]) + cost
	advance()
	return {"ok": true, "reason": ""}


## Runs everyone due before the hero. Until creatures have brains they wait.
func advance() -> void:
	var guard := 0
	while guard < 10000:
		guard += 1
		var next_id := current()
		if next_id == "":
			return
		now = maxi(now, int(next_at[next_id]))
		if next_id == hero_id:
			return
		next_at[next_id] = int(next_at[next_id]) + delay(entities[next_id], ACTION_COST)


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
		"deeds": deeds.to_dict(),
	}


static func from_dict(d: Dictionary, _db: ContentDB) -> Zone:
	var z := Zone.new()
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
