class_name World
extends RefCounted
## The seamless world: the zone the hero is in, the zones they left (frozen as saved
## dictionaries, with the time they were left), and what the world remembers.
## Only the active zone runs; a frozen zone catches up when the hero comes back.

const FOLLOW_RANGE := 6
const OPPOSITE := {"west": "east", "east": "west", "north": "south", "south": "north"}

var active: Zone
var frozen: Dictionary = {}  # zone id -> {"zone": Dictionary, "left_at": ticks}
var dead: Dictionary = {}  # entity id -> {"name", "by", "zone", "turn"}
var hero_data: Hero  # not saved here: the hero file holds it
var talking: Dictionary = {}  # the open conversation {"npc", "node"}; not saved
var db: ContentDB  # not saved
var history: History  # the generated past of the realm the System laid over Earth


## A new world with the hero in `zone_id` at `minute` of the first day.
## A new game in `zone_id` at `minute`, its history written from `seed_value` (the save's
## master seed; the creation screen picks a new one each game).
static func new_game(hero: Hero, content: ContentDB, zone_id: String, minute: int, seed_value := 1) -> World:
	var w := World.new()
	w.db = content
	w.hero_data = hero
	w.history = History.generate(content, seed_value)
	w.active = Zones.build(zone_id, hero, content, minute)
	w.dress_zone(w.active)
	if zone_id == Zones.START_ZONE:
		Quests.start(hero, Zones.INTRO_QUEST)
		w.active.deeds.record("the_light", w.active.turn(), {"actor": "", "target": "brockley", "credit": DeedLog.CREDIT_NONE, "text": "The System speaks in every head at once. Across the Sound, a green-gold light rises over the west of Rathlin."})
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
	if str(action.get("type", "")) == "row":
		return _row(str(action.get("boat", "")))
	if str(action.get("type", "")) == "step":
		var to: Vector2i = action.get("to", Vector2i(-1, -1))
		if not active.grid.in_bounds(to):
			return _step_off(to)
	var result := active.act(action)
	result["crossed"] = false
	_remember_dead()
	return result


## Copies who died in the active zone into the world's memory.
func _remember_dead() -> void:
	for eid: String in active.fallen:
		dead[eid] = (active.fallen[eid] as Dictionary).duplicate()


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
	if active.overburdened(h):
		return {"ok": false, "reason": "overburdened", "crossed": false}
	var ev := h.fire(GameEvent.new(&"before_action", {"action": {"type": "step", "to": to}, "zone": active}))
	if ev.vetoed:
		return {"ok": false, "reason": ev.reason, "crossed": false}
	var t := int(active.next_at[active.hero_id]) + active.step_delay(h, h.pos)
	enter(next, _arrival(side, to, next), t, 99, true)
	return {"ok": true, "reason": "", "crossed": true}


## Places you could travel to on the world map, in map order:
## [{zone, name, turns, why, ok, reason}]. Turns add up the terrain of each place passed into.
## Reasons: here, not_visited, across_the_sound, no_way, hostile_in_sight.
func travel_options() -> Array:
	var out: Array = []
	var threat := active.hero() != null and active.threat_in_sight(active.hero())
	var land := str(Zones.MAP[active.id]["land"]) if Zones.MAP.has(active.id) else ""
	for zid: String in Zones.MAP:
		var option := {"zone": zid, "name": str(Zones.MAP[zid]["name"]), "turns": 0, "why": "", "ok": false, "reason": ""}
		var hops := _hops(active.id, zid)
		if zid == active.id:
			option["reason"] = "here"
		elif not hero_data.visited.has(zid):
			option["reason"] = "not_visited"
		elif str(Zones.MAP[zid]["land"]) != land:
			option["reason"] = "across_the_sound"
		elif hops < 0:
			option["reason"] = "no_way"
		else:
			var parts := PackedStringArray()
			for step in _route(active.id, zid).slice(1):
				var terrain := str(Zones.MAP[step]["terrain"])
				option["turns"] = int(option["turns"]) + int(Zones.TERRAIN_TURNS[terrain])
				parts.append("%s %d at %s" % [terrain, int(Zones.TERRAIN_TURNS[terrain]), Zones.MAP[step]["name"]])
			option["why"] = " + ".join(parts)
			option["reason"] = "hostile_in_sight" if threat else ""
			option["ok"] = not threat
		out.append(option)
	return out


## Travels the world map to a known place on the same land. Takes the terrain turns of each
## place on the way; you arrive on the edge you would have walked in by. Returns {ok, reason, crossed}.
func travel(zone_id: String) -> Dictionary:
	active.advance()
	if active.hero() == null or active.current() != active.hero_id:
		return {"ok": false, "reason": "not_your_turn", "crossed": false}
	if active.overburdened(active.hero()):
		return {"ok": false, "reason": "overburdened", "crossed": false}
	for option: Dictionary in travel_options():
		if str(option["zone"]) != zone_id:
			continue
		if not bool(option["ok"]):
			return {"ok": false, "reason": option["reason"], "crossed": false}
		var path := _route(active.id, zone_id)
		var before := str(path[path.size() - 2])
		var side := ""
		for s: String in Zones.EDGES[before]:
			if str(Zones.EDGES[before][s]) == zone_id:
				side = s
		var rows: Array = Zones.LAYOUTS[zone_id]
		var middle := Vector2i((rows[0] as String).length() / 2, rows.size() / 2)
		var t := int(active.next_at[active.hero_id]) + int(option["turns"]) * Zone.TICKS_PER_TURN
		enter(zone_id, _arrival(side, middle, zone_id), t)
		return {"ok": true, "reason": "", "crossed": true}
	return {"ok": false, "reason": "unknown_place", "crossed": false}


## Zones crossed going from a to b along the edges (breadth first), or -1.
func _hops(a: String, b: String) -> int:
	var path := _route(a, b)
	return path.size() - 1 if not path.is_empty() else -1


## The shortest edge route from a to b, both ends included; empty if none.
func _route(a: String, b: String) -> PackedStringArray:
	var came := {a: ""}
	var queue := PackedStringArray([a])
	while not queue.is_empty():
		var here := queue[0]
		queue.remove_at(0)
		if here == b:
			var out := PackedStringArray()
			var step := b
			while step != "":
				out.insert(0, step)
				step = str(came[step])
			return out
		for side: String in Zones.EDGES.get(here, {}):
			var next := str(Zones.EDGES[here][side])
			if not came.has(next):
				came[next] = here
				queue.append(next)
	return PackedStringArray()


## Rows the boat beside you across the Sound to the far slip. The boat stays there.
func _row(boat_id: String) -> Dictionary:
	active.advance()
	var h := active.hero()
	if h == null or active.current() != active.hero_id:
		return {"ok": false, "reason": "not_your_turn", "crossed": false}
	var boat: Entity = active.entities.get(boat_id)
	if boat == null or not boat.has_part("Boat") or not Zones.CROSSINGS.has(active.id):
		return {"ok": false, "reason": "no_boat", "crossed": false}
	if boat.pos != h.pos and not TileGrid.is_adjacent(boat.pos, h.pos):
		return {"ok": false, "reason": "out_of_reach", "crossed": false}
	if active.overburdened(h):
		return {"ok": false, "reason": "overburdened", "crossed": false}
	var crossing: Dictionary = Zones.CROSSINGS[active.id]
	var to := str(crossing["to"])
	var mooring: Vector2i = Zones.MOORINGS[to]
	var seats := (boat.get_part("Boat") as Boat).seats
	var hull := active.remove_entity(boat_id)
	var t := int(active.next_at[active.hero_id]) + int(crossing["turns"]) * Zone.TICKS_PER_TURN
	enter(to, mooring, t, seats - 1)
	active.bring_in(hull, mooring)
	if Quests.started(hero_data, Zones.INTRO_QUEST):
		Quests.advance(hero_data, Zones.INTRO_QUEST, str(Zones.INTRO_STEPS["row"]))
	active.deeds.record("crossed_the_sound", active.turn(), {"actor": active.hero_id, "target": to, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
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
func enter(zone_id: String, at: Vector2i, t: int, max_followers := 99, walking := false) -> void:
	_remember_dead()
	var party: Array = []
	var hunters := hunters_beside() if walking else PackedStringArray()
	for fid in companions_for_crossing(walking):
		if party.size() < max_followers or hunters.has(fid):
			party.append(active.remove_entity(fid))
	var moving := active.remove_entity(active.hero_id)
	frozen[active.id] = {"zone": active.to_dict(), "left_at": t}
	var z: Zone
	if frozen.has(zone_id):
		z = Zone.from_dict(frozen[zone_id]["zone"], db)
		Zones.upgrade(z, db)
		frozen.erase(zone_id)
		z.catch_up(t)
	else:
		z = Zones.build_zone(zone_id, db)
		z.now = t
		for eid in z.actors():
			z.next_at[eid] = t
	z.bring_in(moving, at, true)
	for group: Array in party:
		var members: Array[Entity] = []
		members.assign(group)
		z.bring_in(members, z.hero().pos)
	z.attach_hero(hero_data)
	dress_zone(z)
	active = z
	hero_data.visit(zone_id, db)
	if Quests.started(hero_data, Zones.INTRO_QUEST) and Zones.INTRO_STEPS.has("enter:" + zone_id):
		Quests.advance(hero_data, Zones.INTRO_QUEST, str(Zones.INTRO_STEPS["enter:" + zone_id]))
	z.plan_all()
	z.advance()


## Who crosses into the next zone with the hero: followers near enough and, when you walk
## off an edge (never into a boat or onto the map), anything hunting you that stands next to
## you (Caves of Qud: monsters that are very close follow you).
func companions_for_crossing(walking := false) -> PackedStringArray:
	var out := followers_near()
	if walking:
		out.append_array(hunters_beside())
	return out


## Creatures hunting the hero from the next tile, in arrival order.
func hunters_beside() -> PackedStringArray:
	var out := PackedStringArray()
	var h := active.hero()
	if h == null:
		return out
	for eid in active.actors():
		var e: Entity = active.entities[eid]
		if eid != active.hero_id and active.is_alive(e) and TileGrid.is_adjacent(e.pos, h.pos) and Stealth.hunting(e, active.hero_id):
			out.append(eid)
	return out


## Who follows the hero and is close enough (6 tiles) to come along, in arrival order.
func followers_near() -> PackedStringArray:
	var out := PackedStringArray()
	var h := active.hero()
	if h == null:
		return out
	for eid in active.actors():
		var brain := (active.entities[eid] as Entity).get_part("Brain") as Brain
		# A follower busy with a fight (kill or flee on top) still follows (Q6 review focus 4).
		if brain != null and brain.leader() == active.hero_id and TileGrid.distance((active.entities[eid] as Entity).pos, h.pos) <= FOLLOW_RANGE:
			out.append(eid)
	return out


## Gives a zone the world's history and turns its relic cache into the relic.
func dress_zone(z: Zone) -> void:
	z.history = history
	Lore.dress(z)


## Takes a class at the level 5 gate and gives the hero on the map its action and passive now.
## Returns "" or the reason (Hero.choose_class).
func choose_class(class_id: String) -> String:
	var why := hero_data.choose_class(db, class_id)
	if why != "":
		return why
	hero_data.refresh_body(db)
	var h := active.hero() if active != null else null
	var powers := h.get_part("SystemPowers") as SystemPowers if h != null else null
	if powers != null:
		powers.refresh(hero_data, db)
	return ""


func to_dict() -> Dictionary:
	var out := {"active": active.to_dict(), "frozen": frozen.duplicate(true), "dead": dead.duplicate(true)}
	if history != null:
		out["history"] = history.to_dict()
	return out


## A saved world. One saved before histories (Q7 and earlier) writes its history from the save's
## master seed, `seed_value`.
static func from_dict(d: Dictionary, content: ContentDB, hero: Hero, seed_value := 1) -> World:
	var w := World.new()
	w.db = content
	w.hero_data = hero
	w.history = History.from_dict(d["history"]) if d.has("history") else History.generate(content, seed_value)
	w.active = Zone.from_dict(d["active"], content)
	Zones.upgrade(w.active, content)
	w.active.attach_hero(hero)
	w.dress_zone(w.active)
	for zid: String in d.get("frozen", {}):
		w.frozen[zid] = JsonUtil.decode(d["frozen"][zid])
	for eid: String in d.get("dead", {}):
		w.dead[eid] = JsonUtil.decode(d["dead"][eid])
	return w
