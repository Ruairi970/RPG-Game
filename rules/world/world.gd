class_name World
extends RefCounted
## The seamless world: the zone the hero is in, the zones they left (frozen as saved
## dictionaries, with the time they were left), and what the world remembers.
## Only the active zone runs; a frozen zone catches up when the hero comes back.

const OPPOSITE := {"west": "east", "east": "west", "north": "south", "south": "north"}

var active: Zone
var frozen: Dictionary = {}  # zone id -> {"zone": Dictionary, "left_at": ticks}
var dead: Dictionary = {}  # entity id -> {"name", "by", "zone", "turn"}
var hero_data: Hero  # not saved here: the hero file holds it
var db: ContentDB  # not saved


## A new world with the hero in `zone_id` at `minute` of the first day.
static func new_game(hero: Hero, content: ContentDB, zone_id: String, minute: int) -> World:
	var w := World.new()
	w.db = content
	w.hero_data = hero
	w.active = Zones.build(zone_id, hero, content, minute)
	return w


## Zones that exist so far: the active one and the frozen ones.
func zone_ids() -> PackedStringArray:
	var out := PackedStringArray([active.id])
	for zid: String in frozen:
		out.append(zid)
	return out


## A hero action. A step off an open edge with a neighbour walks into that zone; any
## other action goes to the active zone. Returns {ok, reason, crossed}.
func act(action: Dictionary) -> Dictionary:
	if str(action.get("type", "")) == "step":
		var to: Vector2i = action.get("to", Vector2i(-1, -1))
		if not active.grid.in_bounds(to):
			return _step_off(to)
	var result := active.act(action)
	result["crossed"] = false
	return result


## Which edge a tile just outside the grid lies past ("" if inside).
func edge_of(to: Vector2i) -> String:
	if to.x < 0:
		return "west"
	if to.x >= active.grid.width:
		return "east"
	if to.y < 0:
		return "north"
	if to.y >= active.grid.height:
		return "south"
	return ""


func _step_off(to: Vector2i) -> Dictionary:
	active.advance()
	var h := active.hero()
	if h == null or not active.is_alive(h):
		return {"ok": false, "reason": "no_hero", "crossed": false}
	if active.current() != active.hero_id:
		return {"ok": false, "reason": "not_your_turn", "crossed": false}
	var side := edge_of(to)
	var next := str((Zones.EDGES.get(active.id, {}) as Dictionary).get(side, ""))
	if next == "" or not TileGrid.is_adjacent(h.pos, to):
		return {"ok": false, "reason": "blocked", "crossed": false}
	var ev := h.fire(GameEvent.new(&"before_action", {"action": {"type": "step", "to": to}, "zone": active}))
	if ev.vetoed:
		return {"ok": false, "reason": ev.reason, "crossed": false}
	var t := int(active.next_at[active.hero_id]) + active.step_delay(h, h.pos)
	enter(next, _arrival(side, to, next), t)
	return {"ok": true, "reason": "", "crossed": true}


## Where you come in when you walk off `side` at `to`: the opposite edge of the next zone,
## keeping the position along the edge (clamped to its size).
func _arrival(side: String, to: Vector2i, next: String) -> Vector2i:
	var rows: Array = Zones.LAYOUTS[next]
	var w := (rows[0] as String).length()
	var hgt := rows.size()
	match side:
		"west":
			return Vector2i(w - 1, clampi(to.y, 0, hgt - 1))
		"east":
			return Vector2i(0, clampi(to.y, 0, hgt - 1))
		"north":
			return Vector2i(clampi(to.x, 0, w - 1), hgt - 1)
	return Vector2i(clampi(to.x, 0, w - 1), 0)


## Moves the hero (with what they carry) into `zone_id`, arriving at the free tile nearest
## `at` and acting at time `t`. The zone left is frozen; the zone entered thaws and catches up,
## or is built fresh on a first visit.
func enter(zone_id: String, at: Vector2i, t: int) -> void:
	var moving := active.remove_entity(active.hero_id)
	frozen[active.id] = {"zone": active.to_dict(), "left_at": t}
	var z: Zone
	if frozen.has(zone_id):
		z = Zone.from_dict(frozen[zone_id]["zone"], db)
		frozen.erase(zone_id)
		z.catch_up(t)
	else:
		z = Zones.build_zone(zone_id, db)
		z.now = t
		for eid in z.actors():
			z.next_at[eid] = t
	z.bring_in(moving, at, true)
	z.attach_hero(hero_data)
	active = z
	hero_data.visit(zone_id, db)
	z.plan_all()
	z.advance()


func to_dict() -> Dictionary:
	return {"active": active.to_dict(), "frozen": frozen.duplicate(true), "dead": dead.duplicate(true)}


static func from_dict(d: Dictionary, content: ContentDB, hero: Hero) -> World:
	var w := World.new()
	w.db = content
	w.hero_data = hero
	w.active = Zone.from_dict(d["active"], content)
	w.active.attach_hero(hero)
	for zid: String in d.get("frozen", {}):
		w.frozen[zid] = JsonUtil.decode(d["frozen"][zid])
	for eid: String in d.get("dead", {}):
		w.dead[eid] = JsonUtil.decode(d["dead"][eid])
	return w
