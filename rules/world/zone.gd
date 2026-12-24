class_name Zone
extends RefCounted
## One map of the world: its grid, the entities on it, the world clock and an energy
## timeline (Caves of Qud's quickness and move speed, with no random jitter).
## The hero wins ties, then the order things arrived in.

const TICKS_PER_TURN := 1000
const TURNS_PER_DAY := 1440
const ACTION_COST := 1000
const STEP_COST_BASE := 100000
const THROW_RANGE := 5
const SEARCH_BONUS := 2  # searching adds this to Dexterity + Ethera
const MAX_THROW_WEIGHT := 5
const CARRIED := Vector2i(-1, -1)  # where a carried item is: in someone's Inventory
const NO_LURE := Vector2i(-1, -1)
const SIGHT_RADIUS := 8  # how far creatures notice others, in tiles
const CARRY_PER_STRENGTH := 15  # Caves of Qud's carry capacity
const BLEED_DRAMS := 4  # blood a bleeding wound leaves on the ground each turn

var id := ""
var grid: TileGrid
var entities: Dictionary = {}  # id -> Entity, insertion order
var hero_id := ""
var now := 0  # ticks
var ticked_turn := -1  # the last turn turn_tick went out for (-1: not yet)
var next_at: Dictionary = {}  # entity id -> ticks
var arrival: Dictionary = {}  # entity id -> int
var deeds := DeedLog.new()
var means := ""  # how the current harm is done ("power:mark", "lightning"); "" means a strike
var lure := NO_LURE  # the last noise that sound hunters go to
var pools: Dictionary = {}  # Vector2i -> {liquid id: drams} (see Liquids)
var built_for := 0  # the milestone whose zone tables built this zone (see Zones.upgrade); 0 before Q6
var heat: Dictionary = {}  # Vector2i -> {"t": temperature, "by": entity id}; tiles off rest (see Fire)
var fallen: Dictionary = {}  # entity id -> {"name", "by", "zone", "turn"}: who died here
var db: ContentDB  # content; not saved
var hero_data: Hero  # the hero behind hero_id, paid experience for kills; not saved
var history: History  # the world's generated past (World.history); not saved here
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
	e.add_part(SystemPowers.from_hero(hero, content))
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


## Puts an item in a holder's Inventory. The item joins the zone if it is new. A stack
## (aetherium) merges into one the holder already has, and the given one is gone.
func give(holder: Entity, item: Entity) -> bool:
	var inv := holder.get_part("Inventory") as Inventory
	if inv == null or inv.items.has(item.id):
		return false
	var stack := item.get_part("Stack") as Stack
	if stack != null:
		for other_id in inv.items:
			var other: Entity = entities.get(other_id)
			if other != null and other.blueprint == item.blueprint and other.has_part("Stack"):
				(other.get_part("Stack") as Stack).count += stack.count
				if entities.has(item.id) and entities[item.id] == item:
					entities.erase(item.id)
					arrival.erase(item.id)
				return true
	if not entities.has(item.id):
		entities[item.id] = item
		arrival[item.id] = _arrivals
		_arrivals += 1
	item.pos = CARRIED
	inv.items.append(item.id)
	return true


## Light, loose things can be carried and thrown: Physics, not solid, weight <= 5.
static func is_light(item: Entity) -> bool:
	var physics := item.get_part("Physics") as Physics
	return physics != null and not physics.solid and physics.weight <= MAX_THROW_WEIGHT and not item.has_part("Anatomy")


## Where a throw from `from` at `to` comes down: on the first creature in the way, else on
## the target, or on the last open tile before a wall or a solid thing.
func landing(from: Vector2i, to: Vector2i) -> Vector2i:
	var last := from
	var line := grid.line_between(from, to)
	line.append(to)
	for p in line:
		if grid.blocks_sight(p):
			return last
		var b := blocker(p)
		if b != "":
			return p if (entities[b] as Entity).has_part("Anatomy") else last
		if p == to and grid.blocks_move(p):
			return last
		last = p
	return last


## Entity ids on a tile, in insertion order. Hidden things you haven't found are left out.
func at(p: Vector2i) -> PackedStringArray:
	var out := PackedStringArray()
	for eid: String in entities:
		var e: Entity = entities[eid]
		if e.pos == p and not is_hidden(e):
			out.append(eid)
	return out


## Being hurt tells a creature who did it: unless it already means to kill or hunt them, it
## hunts toward where they stood (so the next blow is no unaware crit).
func _learn_of(brain: Brain, attacker: Entity) -> void:
	for g: Dictionary in brain.goals:
		if ["kill", "hunt"].has(str(g["kind"])) and str(g.get("target", "")) == attacker.id:
			return
	brain.goals.insert(0, {"kind": "hunt", "target": attacker.id, "to": attacker.pos, "until": turn() + HUNT_TURNS})


## Makes a thing hidden until found (see Hidden).
static func hide_thing(e: Entity, difficulty: int, secret := "") -> void:
	var hidden := PartRegistry.create("Hidden") as Hidden
	hidden.difficulty = difficulty
	hidden.secret = secret
	e.add_part(hidden)


## Whether the hero has yet to find this thing.
func is_hidden(e: Entity) -> bool:
	var hidden := e.get_part("Hidden") as Hidden
	if hidden == null or hidden.found:
		return false
	return not (hidden.secret != "" and hero_data != null and hero_data.secrets.has(hidden.secret))


## Whether the hero, standing next to an unfound thing on or beside `p`, senses it there.
func senses(p: Vector2i) -> bool:
	var h := hero()
	if h == null:
		return false
	for eid: String in entities:
		var e: Entity = entities[eid]
		if e.pos == CARRIED or not is_hidden(e):
			continue
		var near_hero := e.pos == h.pos or TileGrid.is_adjacent(h.pos, e.pos)
		if near_hero and (e.pos == p or TileGrid.is_adjacent(p, e.pos)):
			return true
	return false


## Finds every hidden thing beside the hero that Dexterity + Ethera + `bonus` reaches.
func _notice(h: Entity, bonus: int) -> void:
	if hero_data == null:
		return
	var sense := int(hero_data.attrs.get("dex", 0)) + int(hero_data.attrs.get("eth", 0)) + bonus
	for eid: String in entities.keys():
		var e: Entity = entities[eid]
		if e.pos == CARRIED or not is_hidden(e):
			continue
		if e.pos != h.pos and not TileGrid.is_adjacent(h.pos, e.pos):
			continue
		var hidden := e.get_part("Hidden") as Hidden
		if sense >= hidden.difficulty:
			hidden.found = true
			deeds.record("found", turn(), {"actor": hero_id, "target": eid, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate" if bonus > 0 else "accident"})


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


## Pours all of a carried container onto the hero's tile or one beside it.
func _pour(h: Entity, item_id: String, to: Vector2i) -> String:
	var item: Entity = entities.get(item_id)
	if item == null or not (h.get_part("Inventory") as Inventory).items.has(item_id):
		return "not_carried"
	var held := item.get_part("LiquidContainer") as LiquidContainer
	if held == null:
		return "not_a_container"
	if held.drams <= 0:
		return "empty"
	if to != h.pos and not TileGrid.is_adjacent(h.pos, to):
		return "out_of_reach"
	if not grid.in_bounds(to) or grid.terrain(to) == TileGrid.WALL:
		return "blocked"
	Liquids.pour(self, to, held.liquid, held.drams)
	deeds.record("poured", turn(), {"actor": hero_id, "target": str(to), "item": held.liquid, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	held.drams = 0
	held.liquid = ""
	for eid in actors():
		if (entities[eid] as Entity).pos == to:
			Liquids.coat(self, entities[eid])
	return ""


## Fills a carried container from a pool or the sea on or beside the hero's tile.
func _fill(h: Entity, item_id: String, from: Vector2i) -> String:
	var item: Entity = entities.get(item_id)
	if item == null or not (h.get_part("Inventory") as Inventory).items.has(item_id):
		return "not_carried"
	var held := item.get_part("LiquidContainer") as LiquidContainer
	if held == null:
		return "not_a_container"
	if from != h.pos and not TileGrid.is_adjacent(h.pos, from):
		return "out_of_reach"
	var liquid := Liquids.main(self, from)
	if liquid == "":
		return "nothing_to_fill"
	if held.drams > 0 and held.liquid != liquid:
		return "holds_another_liquid"
	if held.drams >= held.capacity:
		return "full"
	var got := Liquids.take(self, from, liquid, held.capacity - held.drams)
	held.drams += got
	held.liquid = liquid
	deeds.record("filled", turn(), {"actor": h.id, "target": item_id, "item": liquid, "drams": got, "credit": DeedLog.CREDIT_PLAYER if h.id == hero_id else DeedLog.CREDIT_NONE})
	return ""


## A sneaking step takes twice as long as a walking one.
func sneak_step_delay(e: Entity, to: Vector2i) -> int:
	return step_delay(e, to) * 2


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


## One hero action: step{to}, strike{target, part}, throw{item, to}, pick_up{item} or wait.
## Returns {"ok", "reason"}.
## Parts may veto it first through before_action; a veto spends no time.
func act(action: Dictionary) -> Dictionary:
	var deeds_before := deeds.entries.size()
	var result := _act(action)
	PathFeed.observe(self, deeds_before)
	return result


func _act(action: Dictionary) -> Dictionary:
	advance()
	var h := hero()
	if h == null or not _alive(h):
		return _fail("no_hero")
	if current() != hero_id:
		return _fail("not_your_turn")
	var ev := h.fire(GameEvent.new(&"before_action", {"action": action, "zone": self}))
	if ev.vetoed:
		return _fail(ev.reason)
	var cost := 0
	match str(action.get("type", "")):
		"step":
			var to: Vector2i = action.get("to", Vector2i(-1, -1))
			if not grid.can_step(h.pos, to) or blocker(to) != "":
				return _fail("blocked")
			if overburdened(h):
				return _fail("overburdened")
			cost = sneak_step_delay(h, to) if Stealth.sneaking(h) else step_delay(h, to)
			h.pos = to
			entered(h)
		"strike":
			var target: Entity = entities.get(str(action.get("target", "")))
			if target == null or target == h or not target.has_part("Anatomy") or not _alive(target):
				return _fail("no_target_there")
			if not TileGrid.is_adjacent(h.pos, target.pos):
				return _fail("out_of_reach")
			var blow := Combat.strike(self, h, target, str(action.get("part", "torso")), _bonus(h, target.id))
			deeds.record("hero_struck", turn(), {"actor": hero_id, "target": target.id, "target_kind": target.blueprint, "part": blow["part"], "pens": blow["pens"], "damage": blow["damage"], "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
			_noise(h.pos)
			cost = delay(h, ACTION_COST)
		"throw":
			var reason := _throw(h, str(action.get("item", "")), action.get("to", CARRIED))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"pick_up":
			var item: Entity = entities.get(str(action.get("item", "")))
			if item == null or item.pos == CARRIED or is_hidden(item):
				return _fail("nothing_there")
			if item.pos != h.pos and not TileGrid.is_adjacent(h.pos, item.pos):
				return _fail("out_of_reach")
			if not is_light(item):
				return _fail("too_heavy")
			give(h, item)
			Lore.read_relic(self, h, item)
			cost = delay(h, ACTION_COST)
		"wield":
			var inv := h.get_part("Inventory") as Inventory
			var item_id := str(action.get("item", ""))
			if inv == null or not inv.items.has(item_id) or not entities.has(item_id):
				return _fail("not_carried")
			if not (entities[item_id] as Entity).has_part("MeleeWeapon") and not (entities[item_id] as Entity).has_part("MissileWeapon"):
				return _fail("not_a_weapon")
			if (h.get_part("Anatomy") as Anatomy).body.wield_hand() == "":
				return _fail("no_hand")
			inv.wielded = item_id
			cost = delay(h, ACTION_COST)
		"pour":
			var reason := _pour(h, str(action.get("item", "")), action.get("to", h.pos))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"fill":
			var reason := _fill(h, str(action.get("item", "")), action.get("from", h.pos))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"sneak":
			Stealth.toggle(h)
			cost = 0  # free, as in Cataclysm; who notices you is re-planned below
		"blow":
			var item: Entity = entities.get(str(action.get("item", "")))
			if item == null or not (h.get_part("Inventory") as Inventory).items.has(item.id):
				return _fail("not_carried")
			var lure := item.get_part("Lure") as Lure
			if lure == null:
				return _fail("not_a_lure")
			var spot: Vector2i = action.get("to", CARRIED)
			if not grid.in_bounds(spot):
				return _fail("out_of_bounds")
			if TileGrid.distance(h.pos, spot) > lure.range:
				return _fail("too_far")
			_noise(spot)
			cost = delay(h, ACTION_COST)
		"light":
			var item: Entity = entities.get(str(action.get("item", "")))
			var inv := h.get_part("Inventory") as Inventory
			if item == null or not inv.items.has(item.id):
				return _fail("not_carried")
			var flame := item.get_part("LightSource") as LightSource
			if flame == null:
				return _fail("not_a_light")
			if flame.turns_left <= 0:
				return _fail("burnt_out")
			flame.lit = not flame.lit
			cost = delay(h, ACTION_COST)
		"apply":
			var item: Entity = entities.get(str(action.get("item", "")))
			var inv := h.get_part("Inventory") as Inventory
			if item == null or not inv.items.has(item.id):
				return _fail("not_carried")
			var flame := item.get_part("LightSource") as LightSource
			if flame == null:
				return _fail("not_a_light")
			if not flame.lit:
				return _fail("not_lit")
			var spot: Vector2i = action.get("to", Vector2i(-1, -1))
			if spot != h.pos and not TileGrid.is_adjacent(h.pos, spot):
				return _fail("out_of_reach")
			Fire.apply(self, spot, Fire.TORCH_HEAT, h.id)
			deeds.record("set_alight", turn(), {"actor": hero_id, "target": str(spot), "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
			cost = delay(h, ACTION_COST)
		"drop":
			var inv := h.get_part("Inventory") as Inventory
			var item_id := str(action.get("item", ""))
			if inv == null or not inv.take_out(item_id):
				return _fail("not_carried")
			(entities[item_id] as Entity).pos = h.pos
			cost = delay(h, ACTION_COST)
		"take", "put":
			var reason := _container_move(h, str(action["type"]), str(action.get("container", "")), str(action.get("item", "")))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"wear":
			var reason := Equipment.wear(self, h, str(action.get("item", "")))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"take_off":
			var reason := Equipment.take_off(h, str(action.get("item", "")))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"unwield":
			var inv := h.get_part("Inventory") as Inventory
			if inv == null or inv.wielded == "":
				return _fail("nothing_wielded")
			inv.wielded = ""
			cost = delay(h, ACTION_COST)
		"reload":
			var reason := _reload(h)
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"fire":
			var shot := fire_preview(action.get("to", CARRIED))
			if not shot["ok"]:
				return _fail(str(shot["reason"]))
			_fire(h, shot)
			cost = delay(h, ACTION_COST)
		"build":
			var reason := Buildings.build(self, h, str(action.get("building", "")), action.get("to", CARRIED), int(action.get("turn", 0)))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST * (db.buildings[str(action["building"])] as BuildingDef).build_turns)
		"take_down":
			var reason := Buildings.take_down(self, h, str(action.get("target", "")))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST * 2)
		"take_apart":
			var reason := Crafting.take_apart(self, h, str(action.get("item", "")))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"craft":
			var reason := Crafting.craft(self, h, str(action.get("recipe", "")))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"mod":
			var reason := Crafting.mod(self, h, str(action.get("mod", "")), str(action.get("item", "")))
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"smash":
			var spot: Vector2i = action.get("to", CARRIED)
			if Walls.is_wall(self, spot) and not TileGrid.is_adjacent(h.pos, spot):
				return _fail("out_of_reach")
			var reason := Walls.smash(self, h, spot)
			if reason != "":
				return _fail(reason)
			_noise(spot)
			cost = delay(h, ACTION_COST)
		"discharge":
			var reason := Lightning.discharge(self, h, str(action.get("item", "")), action.get("to", CARRIED))
			if reason != "":
				return _fail(reason)
			_noise(action["to"])
			cost = delay(h, ACTION_COST)
		"claim":
			var reason := _claim(h)
			if reason != "":
				return _fail(reason)
			cost = delay(h, ACTION_COST)
		"examine":
			var thing: Entity = entities.get(str(action.get("target", "")))
			if thing == null or thing.pos == CARRIED or is_hidden(thing):
				return _fail("nothing_there")
			if thing.pos != h.pos and not TileGrid.is_adjacent(h.pos, thing.pos):
				return _fail("out_of_reach")
			Lore.examine(self, h, thing)
			cost = delay(h, ACTION_COST)
		"mark", "hold", "salvage":
			_use_power(h, str(action["type"]), str(action.get("target", "")))
			cost = delay(h, ACTION_COST)
		"root", "detonate", "counter", "flurry", "lamp", "burning_glass":
			ClassPowers.use(self, h, action)
			cost = delay(h, ACTION_COST)
		"wait":
			cost = delay(h, ACTION_COST)
		"search":
			_notice(h, SEARCH_BONUS)
			cost = delay(h, ACTION_COST)
		_:
			return _fail("unknown_action")
	var powers := h.get_part("SystemPowers") as SystemPowers
	if powers != null and str(action["type"]) != "hold":
		powers.hold = 0
	cost = _dazed_cost(h, cost)
	next_at[hero_id] = int(next_at[hero_id]) + cost
	if _alive(h) and h.pos != CARRIED:
		_notice(h, 0)
	_replan_harmless()
	advance()
	return {"ok": true, "reason": ""}


## How much `e` can carry (Caves of Qud: 15 x Strength); Pack mule adds 15. Only the hero
## has a limit for now: the people and beasts here carry little.
func carry_capacity(e: Entity) -> int:
	if e.id != hero_id or hero_data == null:
		return 1 << 30
	return CARRY_PER_STRENGTH * int(hero_data.attrs.get("str", 0)) + CARRY_PER_STRENGTH * hero_data.mod(db, "pack")


## The weight of everything `e` carries, held and worn included. A stack weighs as one thing.
func carried_weight(e: Entity) -> int:
	var inv := e.get_part("Inventory") as Inventory
	var total := 0
	if inv == null:
		return 0
	for item_id in inv.items:
		var item: Entity = entities.get(item_id)
		var physics := item.get_part("Physics") as Physics if item != null else null
		total += physics.weight if physics != null else 0
	return total


## Over capacity you can't move, but you can still act (Caves of Qud).
func overburdened(e: Entity) -> bool:
	return carried_weight(e) > carry_capacity(e)


## Takes an item out of, or puts one into, a container next to (or under) the hero. Taking from
## a container someone owns while they can see you is theft. Returns "" or why not.
func _container_move(h: Entity, kind: String, container_id: String, item_id: String) -> String:
	var box: Entity = entities.get(container_id)
	var holder := box.get_part("ItemContainer") as ItemContainer if box != null else null
	if holder == null or box.pos == CARRIED:
		return "no_container"
	if not Buildings.within_reach(self, box, h.pos):
		return "out_of_reach"
	var from := box if kind == "take" else h
	var to := h if kind == "take" else box
	if not (from.get_part("Inventory") as Inventory).take_out(item_id):
		return "not_in_it" if kind == "take" else "not_carried"
	give(to, entities[item_id])  # stacks of the same thing merge
	if kind == "take" and holder.owner != "":
		_theft(holder.owner, box)
	return ""


## Someone who owns what you took sours on you if they saw, and tells the rest of their people.
func _theft(owner_id: String, box: Entity) -> void:
	var owner: Entity = entities.get(owner_id)
	if owner == null or not _alive(owner) or owner.get_part("Brain") == null:
		return
	var h := hero()
	if TileGrid.distance(owner.pos, h.pos) > SIGHT_RADIUS or not grid.can_see(owner.pos, h.pos):
		return
	var until := now + Brain.OPINION_DAYS * TURNS_PER_DAY * TICKS_PER_TURN
	(owner.get_part("Brain") as Brain).add_opinion(hero_id, Factions.WITNESS_OPINION, "you took from %s" % name_of(box.id).to_lower(), until)
	var faction := Factions.faction_of(self, owner)
	if hero_data != null and Factions.REPUTATION_FACTIONS.has(faction):
		hero_data.change_reputation(faction, -Factions.STRIKE_COST, "you stole from %s" % name_of(owner.id))
	deeds.record("stole", turn(), {"actor": hero_id, "target": owner_id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})


## Claims the heart the hero stands on. Returns "" or why not.
func _claim(h: Entity) -> String:
	var heart: Sanctuary = null
	for eid in at(h.pos):
		var s := (entities[eid] as Entity).get_part("Sanctuary") as Sanctuary
		if s != null:
			heart = s
	if heart == null:
		return "no_heart_here"
	if heart.claimed_by != "":
		return "already_claimed"
	for eid in actors():
		var other: Entity = entities[eid]
		if TileGrid.is_adjacent(other.pos, h.pos) and Factions.hostile(self, other, h):
			return "hostile_beside_you"
	heart.claimed_by = hero_id
	deeds.record("claimed", turn(), {"actor": hero_id, "target": heart.entity.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	if hero_data != null:
		hero_data.flags["claimed:" + heart.place] = true
		hero_data.note("claimed_place_of_power", heart.place, {"target": heart.place, "site": id, "text": "You claimed the heart at %s." % Zones.MAP.get(heart.place, {}).get("name", heart.place)})
		if Quests.started(hero_data, Zones.INTRO_QUEST):
			Quests.advance(hero_data, Zones.INTRO_QUEST, str(Zones.INTRO_STEPS["claim"]))
			Quests.finish(hero_data, db, Zones.INTRO_QUEST)
	return ""


## Tiles beasts will not step onto: hearts.
func _barred_to(e: Entity) -> Dictionary:
	var out := {}
	if Factions.faction_of(self, e) != "beasts":
		return out
	for eid: String in entities:
		var other: Entity = entities[eid]
		if other.pos != CARRIED and other.has_part("Sanctuary"):
			out[other.pos] = true
	return out


## Someone picks up the best weapon they carry if it does more damage than what they
## strike with now. Returns true if they took up a new one.
func consider_wielding(e: Entity) -> bool:
	var inv := e.get_part("Inventory") as Inventory
	if inv == null:
		return false
	var best := ""
	var best_damage := int(Combat.weapon(e, self)["damage"])
	for item_id in inv.items:
		var item: Entity = entities.get(item_id)
		var w := item.get_part("MeleeWeapon") as MeleeWeapon if item != null else null
		if w != null and w.damage > best_damage:
			best = item_id
			best_damage = w.damage
	if best == "":
		return false
	inv.wielded = best
	plan_all()
	return true


## A power the hero's SystemPowers already allowed in before_action.
func _use_power(h: Entity, kind: String, target_id: String) -> void:
	var powers := h.get_part("SystemPowers") as SystemPowers
	powers.spend(kind)
	match kind:
		"mark":
			var target: Entity = entities[target_id]
			powers.marks[target_id] = true
			means = "power:mark"
			hurt(target, "torso", 1, h)
			means = ""
			deeds.record("marked", turn(), {"actor": hero_id, "target": target_id, "target_kind": target.blueprint, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
			if not is_alive(target):
				powers.marks.erase(target_id)
		"hold":
			powers.hold = powers.hold_value
		"salvage":
			powers.salvaged[target_id] = true
			powers.scrap += 1
			deeds.record("salvaged", turn(), {"actor": hero_id, "target": target_id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})


func _bonus(attacker: Entity, target_id: String) -> int:
	var powers := attacker.get_part("SystemPowers") as SystemPowers
	return powers.take_bonus(target_id) if powers != null else 0


## What throwing a carried item at `to` would do, without doing it:
## {ok, reason, land, hit (entity id or ""), damage (to the head, armour ignored)}.
func throw_preview(item_id: String, to: Vector2i) -> Dictionary:
	var h := hero()
	var out := {"ok": false, "reason": "", "land": to, "hit": "", "damage": 0}
	var inv := h.get_part("Inventory") as Inventory if h != null else null
	if inv == null or not inv.items.has(item_id) or not entities.has(item_id):
		out["reason"] = "not_carried"
		return out
	var item: Entity = entities[item_id]
	if not is_light(item):
		out["reason"] = "too_heavy"
	elif not grid.in_bounds(to) or TileGrid.distance(h.pos, to) > THROW_RANGE:
		out["reason"] = "out_of_range"
	elif not grid.can_see(h.pos, to):
		out["reason"] = "no_clear_line"
	if out["reason"] != "":
		return out
	out["ok"] = true
	out["land"] = landing(h.pos, to)
	for eid in at(out["land"]):
		var victim: Entity = entities[eid]
		if victim != h and victim.has_part("Anatomy") and _alive(victim):
			out["hit"] = eid
			var damage := (item.get_part("Physics") as Physics).throw_damage
			if damage > 0:
				var powers := h.get_part("SystemPowers") as SystemPowers
				if powers != null:
					damage += (SystemPowers.MARK_BONUS if powers.marks.has(eid) else 0) + (SystemPowers.SCRAP_BONUS if powers.scrap > 0 else 0)
			out["damage"] = damage
			break
	return out


func _throw(h: Entity, item_id: String, to: Vector2i) -> String:
	var preview := throw_preview(item_id, to)
	if not preview["ok"]:
		return str(preview["reason"])
	var inv := h.get_part("Inventory") as Inventory
	var item: Entity = entities[item_id]
	var land: Vector2i = preview["land"]
	var hit := str(preview["hit"])
	inv.take_out(item_id)
	item.pos = land
	var held := item.get_part("LiquidContainer") as LiquidContainer
	if held != null and held.breaks:
		if held.drams > 0:
			Liquids.pour(self, land, held.liquid, held.drams)
		entities.erase(item_id)
		arrival.erase(item_id)
	var flame := item.get_part("LightSource") as LightSource
	if flame != null and flame.lit:
		Fire.apply(self, land, Fire.TORCH_HEAT, h.id)
	var physics := item.get_part("Physics") as Physics
	if hit != "" and physics.throw_damage > 0:
		hurt(entities[hit], "head", physics.throw_damage + _bonus(h, hit), h)
	deeds.record("thrown", turn(), {"actor": hero_id, "target": str(land), "hit": hit, "item": item.blueprint, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	if physics.noisy_on_land:
		_noise(land)
	return ""


## Takes a limb off `victim` (Caves of Qud severing): it drops as an item where they stand,
## and what that hand held falls too. Returns false for a vital part or one already gone.
func sever(victim: Entity, part_id: String, by: Entity) -> bool:
	var body := (victim.get_part("Anatomy") as Anatomy).body
	var held_in := body.wield_hand()
	if not body.sever(part_id):
		return false
	var fx := victim.get_part("Effects") as Effects
	if fx != null:
		fx.list = fx.list.filter(func(effect: Dictionary) -> bool: return str(effect.get("part", "")) != part_id)
	var inv := victim.get_part("Inventory") as Inventory
	if inv != null and inv.wielded != "" and held_in == part_id:
		var item_id := inv.wielded
		inv.take_out(item_id)
		if entities.has(item_id):
			(entities[item_id] as Entity).pos = victim.pos
	Equipment.drop_from(self, victim, part_id)
	var limb := db.blueprints.spawn("severed_limb", "%s_%s" % [victim.id, part_id])
	(limb.get_part("Render") as Render).name = "%s's %s" % [name_of(victim.id), str(Body.LIMB_WORDS.get(part_id, part_id.replace("_", " ")))]
	add(limb, victim.pos)
	deeds.record("severed", turn(), {"actor": by.id if by != null else "", "target": victim.id, "part": part_id, "credit": DeedLog.CREDIT_PLAYER if by != null and by.id == hero_id else DeedLog.CREDIT_NONE})
	return true


## The missile weapon the hero holds, or null.
func held_missile(e: Entity) -> MissileWeapon:
	var inv := e.get_part("Inventory") as Inventory
	if inv == null or inv.wielded == "" or not entities.has(inv.wielded):
		return null
	return (entities[inv.wielded] as Entity).get_part("MissileWeapon") as MissileWeapon


## Loads one piece of the held weapon's ammunition. Returns "" or why not.
func _reload(h: Entity) -> String:
	var w := held_missile(h)
	if w == null:
		return "no_missile_weapon"
	if w.loaded != "":
		return "already_loaded"
	var inv := h.get_part("Inventory") as Inventory
	for item_id in inv.items:
		if (entities[item_id] as Entity).blueprint == w.ammo:
			inv.take_out(item_id)
			w.loaded = item_id
			return ""
	return "no_ammo"


## What a shot at `to` would do, without doing it: {ok, reason, land, hit, part, damage, crit}.
## The shot flies along the exact line and stops at the first creature or wall.
func fire_preview(to: Vector2i) -> Dictionary:
	var h := hero()
	var out := {"ok": false, "reason": "", "land": to, "hit": "", "part": "", "damage": 0, "crit": ""}
	var w := held_missile(h) if h != null else null
	if w == null:
		out["reason"] = "no_missile_weapon"
	elif w.loaded == "":
		out["reason"] = "not_loaded"
	elif not grid.in_bounds(to) or TileGrid.distance(h.pos, to) > w.range:
		out["reason"] = "out_of_missile_range"
	elif not grid.can_see(h.pos, to):
		out["reason"] = "no_clear_shot"
	if out["reason"] != "":
		return out
	out["ok"] = true
	out["land"] = landing(h.pos, to)
	for eid in at(out["land"]):
		var victim: Entity = entities[eid]
		if victim != h and victim.has_part("Anatomy") and _alive(victim):
			var powers := h.get_part("SystemPowers") as SystemPowers
			var p := Combat.missile_preview(self, h, w, victim, "torso", powers.peek_bonus(eid) if powers != null else 0)
			out["hit"] = eid
			out["part"] = p["part"]
			out["damage"] = p["damage"]
			out["crit"] = p["crit"]
			break
	return out


func _fire(h: Entity, shot: Dictionary) -> void:
	var w := held_missile(h)
	var ammo: Entity = entities[w.loaded]
	w.loaded = ""
	ammo.pos = shot["land"]
	var hit := str(shot["hit"])
	var result := {"part": "", "pens": 0, "damage": 0}
	if hit != "":
		result = Combat.missile_strike(self, h, w, entities[hit], "torso", _bonus(h, hit))
	deeds.record("hero_shot", turn(), {"actor": hero_id, "target": hit, "at": str(shot["land"]), "item": ammo.blueprint, "part": result["part"], "pens": result["pens"], "damage": result["damage"], "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	_noise(shot["land"])


## A noise draws sound hunters to its tile; a noise where the hero stands calls them back.
func _noise(p: Vector2i) -> void:
	var hunters := PackedStringArray()
	for eid in actors():
		var brain := (entities[eid] as Entity).get_part("Brain") as Brain
		if brain != null and brain.has_tag("hunts_sound"):
			hunters.append(eid)
	if hunters.is_empty():
		return
	lure = NO_LURE if hero() != null and p == hero().pos else p
	for eid in hunters:
		if str(intent_of(eid).get("kind", "")) == "move" or str(intent_of(eid).get("kind", "")) == "wait":
			_plan(entities[eid])


func turn() -> int:
	return now / TICKS_PER_TURN


## Damage to a part, after the victim's parts had their say (critical condition).
## Being hurt sets the victim's feeling for the attacker to -100. Death drops its items.
func hurt(victim: Entity, part: String, amount: int, attacker: Entity) -> void:
	var anatomy := victim.get_part("Anatomy") as Anatomy
	var brain := victim.get_part("Brain") as Brain
	if brain != null and attacker != null and attacker != victim:
		if brain.leader() == attacker.id:
			brain.clear_goals()  # strike the one you follow and you stop following them
		var provoked := Factions.hostile(self, victim, attacker)
		var until := now + Brain.OPINION_DAYS * TURNS_PER_DAY * TICKS_PER_TURN
		brain.add_opinion(attacker.id, -100, "you hurt them" if attacker.id == hero_id else "%s hurt them" % name_of(attacker.id), until)
		_learn_of(brain, attacker)
		if attacker.id == hero_id and not provoked:
			_unprovoked(victim, until)
	var powers := victim.get_part("SystemPowers") as SystemPowers
	if powers != null and attacker != victim:
		amount = powers.absorb(amount)
	var ev := victim.fire(GameEvent.new(&"before_damage", {"part": part, "amount": amount}))
	if ev.vetoed:
		if ev.reason == CriticalCondition.WOUND:
			deeds.record("critical", turn(), {"actor": victim.id, "part": part, "credit": DeedLog.CREDIT_NONE})
		return
	var was_alive := not anatomy.body.is_dead()
	anatomy.hurt_turn = turn()
	anatomy.body.take_damage(part, amount)
	if was_alive and anatomy.body.is_dead():
		_on_killed(victim, attacker)


## You struck someone who meant you no harm. Others of their faction who see them sour on
## you, and, if they have standing with you, it drops (they tell the rest).
func _unprovoked(victim: Entity, until: int) -> void:
	var faction := Factions.faction_of(self, victim)
	if faction == "" or not Factions.REPUTATION_FACTIONS.has(faction):
		return
	for eid in actors():
		var other: Entity = entities[eid]
		if other == victim or eid == hero_id or Factions.faction_of(self, other) != faction:
			continue
		if TileGrid.distance(other.pos, victim.pos) <= SIGHT_RADIUS and grid.can_see(other.pos, victim.pos):
			(other.get_part("Brain") as Brain).add_opinion(hero_id, Factions.WITNESS_OPINION, "you attacked %s" % name_of(victim.id), until)
	if hero_data != null:
		hero_data.change_reputation(faction, -Factions.STRIKE_COST, "you struck %s" % name_of(victim.id))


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
			if str(it.get("goal_kind", "")) == "follow":
				return "Following %s." % ("you" if str(it["target"]) == hero_id else name_of(str(it["target"])))
			if it.has("activity"):
				return "On the way: %s." % it["activity"]
			var target := str(it.get("target", ""))
			return "Moves toward %s." % ("you" if target == hero_id else name_of(target))
		"ranged":
			return "Hits whoever is on the marked tile for %d (%s)." % [int(it["damage"]), str(it["part"]).replace("_", " ")]
		"flee":
			return "Flees toward home."
		"wait":
			if str(it.get("goal_kind", "")) == "follow":
				return "Following %s." % ("you" if str(it["target"]) == hero_id else name_of(str(it["target"])))
			if bool(it.get("blocked", false)):
				return "Waits: the way is blocked."
			if it.has("activity"):
				var activity := str(it["activity"])
				return "%s%s." % [activity.substr(0, 1).to_upper(), activity.substr(1)]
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
	Trade.restock(self)
	_turn_tick()
	var guard := 0
	while guard < 10000:
		guard += 1
		if hero() == null or not _alive(hero()):
			return
		var next_id := current()
		if next_id == "":
			return
		now = maxi(now, int(next_at[next_id]))
		_turn_tick()
		_tick_effects(entities[next_id])
		if not _alive(entities[next_id]):
			continue
		if next_id == hero_id:
			var powers := hero().get_part("SystemPowers") as SystemPowers
			if powers != null:
				powers.restore(int(next_at[next_id]))
			_show_attacks()
			return
		var e: Entity = entities[next_id]
		next_at[next_id] = int(next_at[next_id]) + execute(e)
		if _alive(e):
			_plan(e)


## When the clock passes into a new turn, one turn_tick {zone, turn, turns} goes to every
## entity with a part that wants it (a hook for Q6's burning, drying and decay).
func _turn_tick() -> void:
	var t := turn()
	if ticked_turn < 0 or t < ticked_turn:
		ticked_turn = t
		return
	if t == ticked_turn:
		return
	var passed := t - ticked_turn
	ticked_turn = t
	Hub.dawn(self, t - passed, t)
	Healing.tick(self, passed)
	for i in passed:
		if not Fire.tick(self):
			break
	for eid: String in entities.keys():
		var e: Entity = entities.get(eid)
		if e == null:
			continue
		for p in e.parts:
			if p.wants(&"turn_tick"):
				e.fire(GameEvent.new(&"turn_tick", {"zone": self, "turn": t, "turns": passed}))
				break


## The hero's turn has come: every attack now on show may land when its turn comes.
func _show_attacks() -> void:
	for eid in actors():
		var it := intent_of(eid)
		if it.has("ready"):
			it["ready"] = true


## Does the creature's shown intent. Returns the ticks it took. An attack planned since the
## hero last acted has not been seen yet, so it does not land: the creature closes in or
## squares up instead, and the attack lands next time.
func execute(e: Entity) -> int:
	var cost := _act_out(e)
	return _dazed_cost(e, cost)


## A dazed creature's action takes twice as long; then the daze is gone. Never a lost turn.
func _dazed_cost(e: Entity, cost: int) -> int:
	var fx := e.get_part("Effects") as Effects
	if fx != null and fx.has("dazed"):
		fx.remove("dazed")
		return cost * 2
	return cost


## Effects tick once at the start of each of the creature's turns: bleeding hurts its part.
func _tick_effects(e: Entity) -> void:
	var fx := e.get_part("Effects") as Effects
	if fx == null or fx.ticked_at == int(next_at[e.id]):
		return
	fx.ticked_at = int(next_at[e.id])
	for effect: Dictionary in fx.list.duplicate():
		if Liquids.COATS.has(str(effect["kind"])):
			effect["turns"] = int(effect["turns"]) - 1
			continue
		if str(effect["kind"]) != "bleeding" or not _alive(e):
			continue
		effect["turns"] = int(effect["turns"]) - 1
		hurt(e, str(effect["part"]), 1, entities.get(str(effect.get("by", ""))))
		Liquids.pour(self, e.pos, "blood", BLEED_DRAMS)
	fx.list = fx.list.filter(func(effect: Dictionary) -> bool: return not (str(effect["kind"]) == "bleeding" or Liquids.COATS.has(str(effect["kind"]))) or int(effect["turns"]) > 0)
	Liquids.coat(self, e)  # standing in a pool keeps you coated


func _act_out(e: Entity) -> int:
	var brain := e.get_part("Brain") as Brain
	var it: Dictionary = brain.intent if brain != null else {}
	if it.has("ready") and not bool(it["ready"]):
		var target: Entity = entities.get(str(it.get("target", "")))
		if str(it["kind"]) == "melee" and target != null and _alive(target) and not TileGrid.is_adjacent(e.pos, target.pos):
			return _step_toward(e, target.pos)
		return delay(e, ACTION_COST)
	match str(it.get("kind", "")):
		"melee":
			var target: Entity = entities.get(str(it["target"]))
			if target != null and target.id == hero_id and _alive(target) and not TileGrid.is_adjacent(e.pos, target.pos):
				deeds.record("spoiled", turn(), {"actor": hero_id, "target": e.id, "target_kind": e.blueprint, "how": "stepped_away", "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
			if target != null and _alive(target) and TileGrid.is_adjacent(e.pos, target.pos):
				brain.attacks_made += 1
				var blow := Combat.strike(self, e, target, str(it["part"]), 0)
				deeds.record("enemy_struck", turn(), {"actor": e.id, "target": target.id, "target_kind": target.blueprint, "part": blow["part"], "pens": blow["pens"], "damage": blow["damage"], "credit": DeedLog.CREDIT_NONE})
			elif target != null:
				return _step_toward(e, target.pos)
		"ranged":
			brain.attacks_made += 1
			for tile: Vector2i in it["tiles"]:
				var b := blocker(tile)
				var victim: Entity = entities.get(b) if b != "" else null
				if victim != null and victim != e and victim.has_part("Anatomy"):
					var blow := Combat.strike(self, e, victim, str(it["part"]), 0)
					deeds.record("enemy_struck", turn(), {"actor": e.id, "target": victim.id, "target_kind": victim.blueprint, "part": blow["part"], "pens": blow["pens"], "damage": blow["damage"], "credit": DeedLog.CREDIT_NONE})
				else:
					deeds.record("enemy_missed", turn(), {"actor": e.id, "target": str(tile), "credit": DeedLog.CREDIT_NONE})
					if str(it.get("target", "")) == hero_id:
						deeds.record("spoiled", turn(), {"actor": hero_id, "target": e.id, "target_kind": e.blueprint, "how": "stepped_away", "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
		"move", "flee":
			var step: Vector2i = it.get("step", e.pos)
			var cost := delay(e, ACTION_COST)
			if step != e.pos and grid.can_step(e.pos, step) and blocker(step) == "":
				cost = step_delay(e, step)
				e.pos = step
				entered(e)
			if bool(it.get("lured", false)) and (e.pos == lure or TileGrid.is_adjacent(e.pos, lure)):
				deeds.record("lured", turn(), {"actor": hero_id, "target": e.id, "target_kind": e.blueprint, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
				lure = NO_LURE
			return cost
	return delay(e, ACTION_COST)


## Shows this creature's next action: Caves of Qud's goal stack. What it senses rebuilds the
## goals it reacts with (investigate a noise, flee what it fears, kill what it hates, flee a
## threat) on top of its standing goals (hunt, follow, stay, guard, wander); the top goal's next
## step is the shown intent. With no goal it follows its schedule, or waits.
func _plan(e: Entity) -> void:
	var brain := e.get_part("Brain") as Brain
	if brain == null:
		return
	_perceive(e, brain)
	brain.intent = _goal_intent(e, brain)
	if brain.intent.is_empty():
		brain.intent = _scheduled(e)


## Goals rebuilt every plan from what it senses, lowest first.
const REACTIVE_GOALS: PackedStringArray = ["flee", "kill", "investigate"]
## Turns a creature keeps looking where it last saw a target it lost (Qud's MoveTo after Kill).
const HUNT_TURNS := 5


func _perceive(e: Entity, brain: Brain) -> void:
	var old_kill: Dictionary = {}
	var standing: Array = []
	for g: Dictionary in brain.goals:
		if str(g["kind"]) == "kill":
			old_kill = g
		elif not REACTIVE_GOALS.has(str(g["kind"])):
			standing.append(g)
	var target := _nearest_hostile(e)
	if target != null:
		standing = standing.filter(func(g: Dictionary) -> bool: return str(g["kind"]) != "hunt")
	elif not old_kill.is_empty():
		var lost: Entity = entities.get(str(old_kill["target"]))
		if lost != null and _alive(lost) and old_kill.has("last_seen"):
			standing = standing.filter(func(g: Dictionary) -> bool: return str(g["kind"]) != "hunt")
			standing.append({"kind": "hunt", "target": lost.id, "to": old_kill["last_seen"], "until": turn() + HUNT_TURNS})
	var reactive: Array = []
	if target == null and brain.has_tag("flees"):
		var threat := _nearest_threat(e)
		if threat != null:
			reactive.append({"kind": "flee", "from": threat.id})
	if target != null:
		reactive.append({"kind": "kill", "target": target.id, "last_seen": target.pos})
	var feared := _nearest_threat(e, brain.fears) if not brain.fears.is_empty() else null
	if feared != null:
		reactive.append({"kind": "flee", "from": feared.id})
	if brain.has_tag("hunts_sound") and lure != NO_LURE:
		reactive.append({"kind": "investigate", "at": lure})
	brain.goals = standing + reactive


## The top goal's next step, popping goals that are done. Returns {} when no goal is left.
func _goal_intent(e: Entity, brain: Brain) -> Dictionary:
	while not brain.goals.is_empty():
		var goal := brain.top_goal()
		var shown := _goal_step(e, brain, goal)
		if not shown.is_empty():
			return shown
		brain.goals.pop_back()
	return {}


## One goal's next step, or {} when the goal is done or can't go on.
func _goal_step(e: Entity, brain: Brain, goal: Dictionary) -> Dictionary:
	match str(goal["kind"]):
		"investigate":
			return {"kind": "move", "target": "", "goal": lure, "lured": true, "step": _next_step(e, lure)}
		"flee":
			var threat: Entity = entities.get(str(goal["from"]))
			if threat == null:
				return {}
			return {"kind": "flee", "from": threat.id, "step": _flee_step(e, threat)}
		"kill":
			var target: Entity = entities.get(str(goal["target"]))
			if target == null or not _alive(target):
				return {}
			return _attack_intent(e, brain, target)
		"hunt":
			var to: Vector2i = goal["to"]
			if turn() > int(goal["until"]) or e.pos == to:
				return {}
			var step := _next_step(e, to)
			if step == e.pos or blocker(step) != "":
				return {}
			return {"kind": "move", "target": str(goal["target"]), "goal": to, "lured": false, "step": step, "goal_kind": "hunt"}
		"follow":
			var leader_id := str(goal["leader"])
			var leader: Entity = entities.get(leader_id)
			if fallen.has(leader_id) or (leader != null and not _alive(leader)):
				return {}
			if leader == null:  # gone to another zone: the order stands until they return
				return {"kind": "wait", "target": leader_id, "goal_kind": "follow"}
			var shown := {"kind": "wait", "target": leader.id, "goal_kind": "follow"}
			if TileGrid.distance(e.pos, leader.pos) > 2:
				var step := _next_step(e, leader.pos)
				if step != e.pos and blocker(step) == "":
					shown = {"kind": "move", "target": leader.id, "goal": leader.pos, "lured": false, "step": step, "goal_kind": "follow"}
			return shown
		"stay":
			return _go_and_wait(e, goal["at"], "waiting here", "stay")
		"guard":
			var at: Vector2i = goal["at"]
			if TileGrid.distance(e.pos, at) <= int(goal.get("radius", 0)):
				return {"kind": "wait", "activity": "guarding this place", "goal_kind": "guard"}
			return _go_and_wait(e, at, "guarding this place", "guard")
		"wander":
			return _wander_step(e, goal["at"], int(goal.get("radius", 3)))
	return {}


## Walk to `at` and wait there, showing `activity` either way.
func _go_and_wait(e: Entity, at: Vector2i, activity: String, kind: String) -> Dictionary:
	if e.pos == at:
		return {"kind": "wait", "activity": activity, "goal_kind": kind}
	var step := _next_step(e, at)
	if step == e.pos or blocker(step) != "":
		return {"kind": "wait", "blocked": true, "activity": activity, "goal_kind": kind}
	return {"kind": "move", "target": "", "goal": at, "lured": false, "step": step, "activity": activity, "goal_kind": kind}


## Qud's Wander, made deterministic: the open neighbours within `radius` of `at`, in N, E, S, W
## order, and the turn number picks one.
func _wander_step(e: Entity, at: Vector2i, radius: int) -> Dictionary:
	var options: Array[Vector2i] = []
	var barred := _barred_to(e)
	for d in TileGrid.NEIGHBOURS:
		var p: Vector2i = e.pos + d
		if grid.can_step(e.pos, p) and blocker(p) == "" and not barred.has(p) and TileGrid.distance(p, at) <= radius:
			options.append(p)
	if options.is_empty():
		return {"kind": "wait", "activity": "wandering", "goal_kind": "wander"}
	return {"kind": "move", "target": "", "goal": at, "lured": false, "step": options[turn() % options.size()], "activity": "wandering", "goal_kind": "wander"}


## Strike the target if beside it, shoot if it is a thrower in range, else close in.
func _attack_intent(e: Entity, brain: Brain, target: Entity) -> Dictionary:
	if brain.has_tag("ranged") and not TileGrid.is_adjacent(e.pos, target.pos) and TileGrid.distance(e.pos, target.pos) <= THROW_RANGE:
		var shot := Combat.preview(e, target, "torso", 0, self)
		return {"kind": "ranged", "target": target.id, "tiles": [target.pos], "part": shot["part"], "damage": shot["damage"], "ready": false}
	if TileGrid.is_adjacent(e.pos, target.pos):
		var part := "torso"
		if not brain.aim_parts.is_empty():
			part = brain.aim_parts[brain.attacks_made % brain.aim_parts.size()]
			var aimed := (target.get_part("Anatomy") as Anatomy).body.part(part)
			if aimed == null or aimed.is_crippled():
				part = "torso"
		var blow := Combat.preview(e, target, part, 0, self)
		return {"kind": "melee", "target": target.id, "part": blow["part"], "damage": blow["damage"], "ready": false}
	return {"kind": "move", "target": target.id, "goal": target.pos, "lured": false, "step": _next_step(e, target.pos)}


## With nothing hostile in sight: go where the schedule says, or wait there.
func _scheduled(e: Entity) -> Dictionary:
	var schedule := e.get_part("Schedule") as Schedule
	if schedule == null:
		return {"kind": "wait"}
	var entry := schedule.entry_at(minute_of_day())
	if entry.is_empty():
		return {"kind": "wait"}
	var goal: Vector2i = entry["at"]
	var activity := str(entry["activity"])
	if e.pos == goal:
		return {"kind": "wait", "activity": activity}
	var step := _next_step(e, goal)
	if step == e.pos or blocker(step) != "":
		return {"kind": "wait", "blocked": true, "activity": activity}
	return {"kind": "move", "target": "", "goal": goal, "lured": false, "step": step, "activity": activity}


## One step toward home, or, at home or with no way there, the step that gets furthest
## from the threat (ties by neighbour order). Standing still if cornered.
func _flee_step(e: Entity, threat: Entity) -> Vector2i:
	var schedule := e.get_part("Schedule") as Schedule
	if schedule != null and schedule.home != Vector2i(-1, -1) and e.pos != schedule.home:
		var step := _next_step(e, schedule.home)
		if step != e.pos and blocker(step) == "":
			return step
	var best := e.pos
	var best_d := TileGrid.distance(e.pos, threat.pos)
	var barred := _barred_to(e)
	for d in TileGrid.NEIGHBOURS:
		var p: Vector2i = e.pos + d
		if grid.can_step(e.pos, p) and blocker(p) == "" and not barred.has(p) and TileGrid.distance(p, threat.pos) > best_d:
			best = p
			best_d = TileGrid.distance(p, threat.pos)
	return best


## Moves and waits are harmless, so they follow the hero at once; attacks stay as shown.
func _replan_harmless() -> void:
	for eid in actors():
		if eid != hero_id and not ["melee", "ranged"].has(str(intent_of(eid).get("kind", ""))):
			_plan(entities[eid])


## True when something that would attack e is in its sight.
func threat_in_sight(e: Entity) -> bool:
	return _nearest_threat(e) != null


## The nearest actor in sight that e would attack: by distance, then insertion order.
func _nearest_hostile(e: Entity) -> Entity:
	return _nearest(e, false)


## The nearest actor in sight that would attack e (only of these factions, if given).
func _nearest_threat(e: Entity, factions: PackedStringArray = []) -> Entity:
	return _nearest(e, true, factions)


func _nearest(e: Entity, threats: bool, factions: PackedStringArray = []) -> Entity:
	var best: Entity = null
	for eid in actors():
		var other: Entity = entities[eid]
		if other == e or not Stealth.can_notice(self, e, other):
			continue
		if not factions.is_empty() and not factions.has(Factions.faction_of(self, other)):
			continue
		if not (Factions.hostile(self, other, e) if threats else Factions.hostile(self, e, other)):
			continue
		if best == null or TileGrid.distance(e.pos, other.pos) < TileGrid.distance(e.pos, best.pos):
			best = other
	return best


func _next_step(e: Entity, goal: Vector2i) -> Vector2i:
	var occupied := _barred_to(e)
	for eid: String in entities:
		var other: Entity = entities[eid]
		if other != e and blocker(other.pos) != "":
			occupied[other.pos] = true
	var steps := grid.path(e.pos, goal, occupied, occupied.has(goal))
	return steps[0] if not steps.is_empty() else e.pos


## Someone has just stepped onto a tile: entered_cell goes to them, then the pool there coats them.
func entered(e: Entity) -> void:
	e.fire(GameEvent.new(&"entered_cell", {"zone": self, "at": e.pos}))
	Liquids.coat(self, e)


func _step_toward(e: Entity, goal: Vector2i) -> int:
	if TileGrid.is_adjacent(e.pos, goal) and blocker(goal) != "":
		return delay(e, ACTION_COST)
	var step := _next_step(e, goal)
	if step != e.pos and blocker(step) == "":
		var cost := step_delay(e, step)
		e.pos = step
		entered(e)
		return cost
	return delay(e, ACTION_COST)


## A creature whose attack on the hero was on show, and will now never land: the hero spoiled it.
func _spoil_if_aimed_at_hero(e: Entity, how: String) -> void:
	var it := intent_of(e.id)
	if not bool(it.get("ready", false)) or not ["melee", "ranged"].has(str(it.get("kind", ""))):
		return
	var at_hero := str(it.get("target", "")) == hero_id
	if not at_hero and it.has("tiles") and hero() != null:
		at_hero = (it["tiles"] as Array).has(hero().pos)
	if at_hero:
		deeds.record("spoiled", turn(), {"actor": hero_id, "target": e.id, "target_kind": e.blueprint, "how": how, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})


func _on_killed(victim: Entity, killer: Entity) -> void:
	var by := killer.id if killer != null else ""
	var credit := DeedLog.CREDIT_PLAYER if by == hero_id else DeedLog.CREDIT_NONE
	deeds.record("killed", turn(), {"actor": by, "target": victim.id, "target_kind": victim.blueprint, "means": means if means != "" else "strike", "credit": credit})
	_spoil_if_aimed_at_hero(victim, "killed")
	Hub.move_out(self, victim.id)
	fallen[victim.id] = {"name": name_of(victim.id), "by": by, "by_name": name_of(by) if by != "" else "", "zone": id, "turn": turn()}
	var faction := Factions.faction_of(self, victim)
	if credit == DeedLog.CREDIT_PLAYER:
		Rite.on_killed_by_hero(self, hero_data, victim.id)
	if credit == DeedLog.CREDIT_PLAYER and hero_data != null and Factions.REPUTATION_FACTIONS.has(faction):
		hero_data.change_reputation(faction, -Factions.KILL_COST, "you killed %s" % name_of(victim.id))
	var brain := victim.get_part("Brain") as Brain
	if credit == DeedLog.CREDIT_PLAYER and hero_data != null and brain != null:
		hero_data.gain_xp(hero_data.kill_xp(brain.level), db)
	var inv := victim.get_part("Inventory") as Inventory
	if inv == null:
		return
	for item_id in inv.items:
		if entities.has(item_id):
			(entities[item_id] as Entity).pos = victim.pos
	inv.items = PackedStringArray()
	inv.wielded = ""
	inv.worn = {}


## Takes an entity out of the zone with everything it carries (its items first-in order),
## for moving it to another zone. Returns [entity, carried items...]; empty if absent.
func remove_entity(eid: String) -> Array[Entity]:
	var out: Array[Entity] = []
	var e: Entity = entities.get(eid)
	if e == null:
		return out
	out.append(e)
	var inv := e.get_part("Inventory") as Inventory
	if inv != null:
		for item_id in inv.items:
			if entities.has(item_id):
				out.append_array(remove_entity(item_id))
	var missile := e.get_part("MissileWeapon") as MissileWeapon
	if missile != null and missile.loaded != "" and entities.has(missile.loaded):
		out.append_array(remove_entity(missile.loaded))  # the round in a loaded sling goes too
	entities.erase(eid)
	next_at.erase(eid)
	arrival.erase(eid)
	if eid == hero_id:
		hero_id = ""
	return out


## Brings entities from another zone in: the first stands on the free tile nearest `at`,
## the rest are what it carries. The first becomes the hero when `as_hero`. Acts at `now`.
func bring_in(moving: Array[Entity], at: Vector2i, as_hero := false) -> bool:
	if moving.is_empty():
		return false
	var e := moving[0]
	e.pos = CARRIED
	var spot := place_near(e, at)
	if spot == NO_LURE:
		return false
	e.pos = spot
	for m in moving:
		entities[m.id] = m
		arrival[m.id] = _arrivals
		_arrivals += 1
	if as_hero:
		hero_id = e.id
	if _is_actor(e):
		next_at[e.id] = now
	return true


## The free walkable tile nearest `at` (by distance, then row, then column) that no solid
## thing other than `e` holds, or (-1, -1) if there is none. Things that are not solid
## (a boat, a rock) can share a tile, so only the terrain matters for them.
func place_near(e: Entity, at: Vector2i) -> Vector2i:
	var physics := e.get_part("Physics") as Physics
	var shares := physics != null and not physics.solid and not e.has_part("Anatomy")
	var reach := maxi(grid.width, grid.height)
	for r in reach + 1:
		for y in range(at.y - r, at.y + r + 1):
			for x in range(at.x - r, at.x + r + 1):
				var p := Vector2i(x, y)
				if TileGrid.distance(p, at) != r or not grid.in_bounds(p) or grid.blocks_move(p):
					continue
				var b := blocker(p)
				if shares or b == "" or b == e.id:
					return p
	return NO_LURE


## A frozen zone wakes at `to_ticks`. Nothing fought while it slept: the living with a
## schedule stand where it puts them now (the nearest free tile if theirs is taken),
## everyone acts from now, old noises are forgotten, and intents are shown afresh.
func catch_up(to_ticks: int) -> void:
	if ticked_turn < 0:
		ticked_turn = turn()  # the clock starts where the zone was left, so the time away counts
	now = maxi(now, to_ticks)
	lure = NO_LURE
	_turn_tick()  # the time away passes here, before anyone arrives carrying their own clock
	for eid in actors():
		if eid == hero_id:
			continue
		next_at[eid] = now
		var e: Entity = entities[eid]
		var schedule := e.get_part("Schedule") as Schedule
		if schedule == null:
			continue
		var entry := schedule.entry_at(minute_of_day())
		if entry.is_empty() or e.pos == entry["at"]:
			continue
		var was := e.pos
		e.pos = CARRIED
		var spot := place_near(e, entry["at"])
		e.pos = spot if spot != NO_LURE else was
	plan_all()


## After loading: the Hero behind hero_id gets kill experience again, and the hero entity
## shares the Hero's own body, so wounds stay in one place.
func attach_hero(hero_obj: Hero) -> void:
	hero_data = hero_obj
	var h := hero()
	if h != null and h.has_part("Anatomy"):
		(h.get_part("Anatomy") as Anatomy).body = hero_obj.body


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
		"lure": [lure.x, lure.y],
		"ticked_turn": ticked_turn,
		"pools": _pools_to_list(),
		"heat": _heat_to_list(),
		"built_for": built_for,
		"wall_damage": grid.wall_damage.keys().map(func(p: Vector2i) -> Array: return [p.x, p.y, int(grid.wall_damage[p])]),
		"deeds": deeds.to_dict(),
		"fallen": fallen.duplicate(true),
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
	z.ticked_turn = int(d.get("ticked_turn", -1))
	z.built_for = int(d.get("built_for", 0))
	var l: Array = d.get("lure", [-1, -1])
	z.lure = Vector2i(int(l[0]), int(l[1]))
	for entry: Array in d.get("pools", []):
		var pool := {}
		for liquid: String in (entry[2] as Dictionary):
			pool[liquid] = int(entry[2][liquid])
		z.pools[Vector2i(int(entry[0]), int(entry[1]))] = pool
	for entry: Array in d.get("wall_damage", []):
		z.grid.wall_damage[Vector2i(int(entry[0]), int(entry[1]))] = int(entry[2])
	for entry: Array in d.get("heat", []):
		z.heat[Vector2i(int(entry[0]), int(entry[1]))] = {"t": int(entry[2]), "by": str(entry[3])}
	z.deeds = DeedLog.from_dict(d.get("deeds", {}))
	for eid: String in d.get("fallen", {}):
		z.fallen[eid] = JsonUtil.decode(d["fallen"][eid])
	return z


## Pools as [x, y, {liquid: drams}] in the order they were made (a save keeps the order).
func _pools_to_list() -> Array:
	var out: Array = []
	for p: Vector2i in pools:
		out.append([p.x, p.y, (pools[p] as Dictionary).duplicate()])
	return out


## Hot tiles as [x, y, temperature, by].
func _heat_to_list() -> Array:
	var out: Array = []
	for p: Vector2i in heat:
		out.append([p.x, p.y, int(heat[p]["t"]), str(heat[p]["by"])])
	return out


func _is_actor(e: Entity) -> bool:
	return e.has_part("Anatomy") and e.has_part("Speed")


func is_alive(e: Entity) -> bool:
	return _alive(e)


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
