class_name TacticsFight
extends RefCounted
## One fight on the grid, Caves of Qud and Cataclysm structure, deterministic
## (docs/design/tactics.md). The same setup and action trace always give the same deeds.
##
## Time: every action costs TICKS / speed ticks; the actor with the lowest next tick
## acts next (the hero wins ties). Every enemy always shows its next action:
## - melee: hits the named actor's part, only if still beside it when the enemy acts;
##   otherwise the enemy steps toward it instead;
## - ranged: hits whoever stands on the shown tiles (locked when shown);
## - move: steps toward its goal (re-planned whenever the hero acts, it is harmless).

const TICKS := 400
const THROW_RANGE := 5
const MARK_RANGE := 6
const COSTS := {"mark": 4, "hold": 3, "salvage": 2}
const WOUND_DEATHS_DOOR := "deaths_door"

const OUTCOME_ONGOING := ""
const OUTCOME_VICTORY := "victory"
const OUTCOME_DEFEAT := "defeat"
const OUTCOME_RETREAT := "retreat"

var id: String
var grid: TileGrid
var actors: Dictionary = {}  # id -> TacticsActor, insertion order
var props: Dictionary = {}  # id -> {"id", "kind", "pos"}
var hero_id := ""
var intents: Dictionary = {}  # enemy id -> {kind, target, part, damage, tiles, step}
var deeds: DeedLog
var outcome := OUTCOME_ONGOING
var ambush := false
var damage_bonus := 0
var hero_effects: PackedStringArray = []
var items: Dictionary = {}  # throwables carried: "rock", "noisemaker" -> count
var energy := 0
var max_energy := 0
var energy_restored := 0
var max_cast := 8
var hold_value := 2
var actions_taken := 0
var skill_uses: Dictionary = {}
var victory_source := ""

var _marks: Dictionary = {}
var _scrap := 0
var _salvaged: Dictionary = {}
var _hold := 0
var _lure := Vector2i(-1, -1)
var _source := ""
var _restored_at := -1
var _arrivals := 0


func _init(fight_id: String = "fight", tile_grid: TileGrid = null) -> void:
	id = fight_id
	grid = tile_grid if tile_grid != null else TileGrid.from_layout(PackedStringArray(["."]))
	deeds = DeedLog.new(fight_id)


# --- setup ---------------------------------------------------------------------------

func add_actor(actor: TacticsActor, at: Vector2i) -> bool:
	if grid.blocks_move(at) or occupant(at) != "":
		return false
	actor.pos = at
	actor.arrival = _arrivals
	_arrivals += 1
	actors[actor.id] = actor
	if actor.team == TacticsActor.TEAM_PLAYER:
		hero_id = actor.id
	return true


func add_prop(prop_id: String, kind: String, at: Vector2i) -> bool:
	if grid.blocks_move(at) or occupant(at) != "":
		return false
	props[prop_id] = {"id": prop_id, "kind": kind, "pos": at}
	return true


## Call once after setup. In an ambush the enemies act before the hero.
func start() -> void:
	for actor_id: String in actors:
		var a: TacticsActor = actors[actor_id]
		a.next_at = 0
	if ambush:
		hero().next_at = delay(hero())
	energy = max_energy
	for actor_id: String in actors:
		var a: TacticsActor = actors[actor_id]
		if a.team == TacticsActor.TEAM_ENEMY:
			_plan(a)
	_advance()


# --- queries ---------------------------------------------------------------------------

func hero() -> TacticsActor:
	return actors.get(hero_id)


func occupant(at: Vector2i) -> String:
	for actor_id: String in actors:
		var a: TacticsActor = actors[actor_id]
		if a.is_alive() and a.pos == at:
			return actor_id
	for prop_id: String in props:
		if props[prop_id]["pos"] == at:
			return prop_id
	return ""


func delay(a: TacticsActor, mult: int = 1) -> int:
	return int(ceil(float(TICKS * mult) / maxi(1, a.speed)))


func current() -> String:
	var best: TacticsActor = null
	for actor_id: String in actors:
		var a: TacticsActor = actors[actor_id]
		if not a.is_alive() or (a.team != TacticsActor.TEAM_PLAYER and a.team != TacticsActor.TEAM_ENEMY):
			continue
		if best == null or _before(a, best):
			best = a
	return best.id if best != null else ""


func _before(a: TacticsActor, b: TacticsActor) -> bool:
	if a.next_at != b.next_at:
		return a.next_at < b.next_at
	if (a.id == hero_id) != (b.id == hero_id):
		return a.id == hero_id
	return a.arrival < b.arrival


func is_hero_turn() -> bool:
	return outcome == OUTCOME_ONGOING and current() == hero_id


## Who acts next, for the next `count` actions, assuming each takes a normal action.
func timeline(count: int = 6) -> PackedStringArray:
	var at := {}
	for actor_id: String in actors:
		at[actor_id] = (actors[actor_id] as TacticsActor).next_at
	var out := PackedStringArray()
	for i in count:
		var best: TacticsActor = null
		for actor_id: String in actors:
			var a: TacticsActor = actors[actor_id]
			if not a.is_alive() or (a.team != TacticsActor.TEAM_PLAYER and a.team != TacticsActor.TEAM_ENEMY):
				continue
			if best == null or int(at[a.id]) < int(at[best.id]) or (int(at[a.id]) == int(at[best.id]) and ((a.id == hero_id and best.id != hero_id) or (a.id != hero_id and best.id != hero_id and a.arrival < best.arrival))):
				best = a
		if best == null:
			break
		out.append(best.id)
		at[best.id] = int(at[best.id]) + delay(best)
	return out


func intent_of(actor_id: String) -> Dictionary:
	return intents.get(actor_id, {})


## Plain words for a shown intent.
func describe_intent(actor_id: String) -> String:
	var it := intent_of(actor_id)
	match str(it.get("kind", "")):
		"melee":
			var whose := "your" if str(it["target"]) == hero_id else "%s's" % it["target"]
			return "Hits %s %s for %d if still beside it; otherwise follows." % [whose, str(it["part"]).replace("_", " "), int(it["damage"])]
		"ranged":
			return "Hits whoever is on the marked tile for %d (%s)." % [int(it["damage"]), str(it["part"]).replace("_", " ")]
		"move":
			return "Moves toward %s." % ("the noise" if bool(it.get("lured", false)) else "you")
	return "Waits."


func is_marked(actor_id: String) -> bool:
	return _marks.has(actor_id)


func scrap() -> int:
	return _scrap


func at_deaths_door() -> bool:
	for part_id: String in hero().body.parts:
		if (hero().body.parts[part_id] as BodyPart).wounds.has(WOUND_DEATHS_DOOR):
			return true
	return false


# --- the hero ---------------------------------------------------------------------------

## One hero action. Returns {"ok", "reason"}.
## step{to}, strike{target, part}, throw{item, to}, wait, mark{target}, hold, salvage{target}.
func act(action: Dictionary) -> Dictionary:
	if outcome != OUTCOME_ONGOING:
		return _fail("fight_over")
	if not is_hero_turn():
		return _fail("not_your_turn")
	var was_hold := _hold
	_hold = 0
	_source = str(action.get("type", ""))
	var result: Dictionary
	var mult := 1
	match _source:
		"step":
			result = _step(action.get("to", Vector2i.ZERO))
			if result["ok"]:
				mult = int(result["mult"])
		"strike":
			result = _strike(str(action.get("target", "")), str(action.get("part", "torso")))
		"throw":
			result = _throw(str(action.get("item", "")), action.get("to", Vector2i.ZERO))
		"wait":
			result = {"ok": true, "reason": ""}
		"mark":
			result = _mark(str(action.get("target", "")))
		"hold":
			result = _act_hold()
		"salvage":
			result = _salvage(str(action.get("target", "")))
		_:
			result = _fail("unknown_action")
	_source = ""
	if not result["ok"]:
		_hold = was_hold
		return result
	actions_taken += 1
	if outcome == OUTCOME_ONGOING:
		hero().next_at += delay(hero(), mult)
		_refresh_moves()
		_advance()
	return {"ok": true, "reason": ""}


func retreat() -> void:
	if outcome == OUTCOME_ONGOING:
		outcome = OUTCOME_RETREAT
		deeds.record("retreated", actions_taken, {"actor": hero_id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})


func _step(to: Vector2i) -> Dictionary:
	var h := hero()
	if not h.body.can_walk():
		return _fail("cannot_walk")
	if not grid.can_step(h.pos, to):
		return _fail("cannot_step_there")
	if occupant(to) != "":
		return _fail("tile_taken")
	var mult := grid.enter_cost(to)
	for leg in ["leg_l", "leg_r"]:
		var part := h.body.part(leg)
		if part != null and part.is_crippled():
			mult *= 2
			break
	h.pos = to
	return {"ok": true, "reason": "", "mult": mult}


func _strike(target_id: String, part: String) -> Dictionary:
	var target: TacticsActor = actors.get(target_id)
	if target == null or not target.is_alive() or target.team != TacticsActor.TEAM_ENEMY:
		return _fail("no_enemy_there")
	if not TileGrid.is_adjacent(hero().pos, target.pos):
		return _fail("out_of_reach")
	var damage := hero().strike + _hit_bonus(target)
	if part.begins_with("arm") or part.begins_with("leg"):
		damage += _effect_mod("limb_strike")
	var hit := _hurt(target, part, damage)
	_use_skill("melee")
	deeds.record("hero_struck", actions_taken, {"actor": hero_id, "target": target.id, "target_kind": target.kind, "part": hit, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	_noise(hero().pos)
	if not target.is_alive():
		_on_killed(target, hero_id)
	return {"ok": true, "reason": ""}


func _throw(item: String, to: Vector2i) -> Dictionary:
	if int(items.get(item, 0)) <= 0:
		return _fail("not_carried")
	if not grid.in_bounds(to) or TileGrid.distance(hero().pos, to) > THROW_RANGE:
		return _fail("out_of_range")
	if not grid.can_see(hero().pos, to) or grid.blocks_sight(to):
		return _fail("no_clear_line")
	items[item] = int(items[item]) - 1
	_use_skill("throwing")
	deeds.record("thrown", actions_taken, {"actor": hero_id, "target": str(to), "item": item, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	match item:
		"rock":
			var victim: TacticsActor = actors.get(occupant(to))
			if victim != null and victim.team == TacticsActor.TEAM_ENEMY:
				_hurt(victim, "head", 1 + _hit_bonus(victim))
				if not victim.is_alive():
					_on_killed(victim, hero_id)
		"noisemaker":
			_noise(to)
	return {"ok": true, "reason": ""}


## Wildcaller: a thorn of light at a target in sight, 1 damage; the next hit on it +2.
func _mark(target_id: String) -> Dictionary:
	if not hero_effects.has("verb:mark"):
		return _fail("not_learned")
	var target: TacticsActor = actors.get(target_id)
	if target == null or not target.is_alive() or target.team != TacticsActor.TEAM_ENEMY:
		return _fail("no_enemy_there")
	if TileGrid.distance(hero().pos, target.pos) > MARK_RANGE or not grid.can_see(hero().pos, target.pos):
		return _fail("not_in_sight")
	var cost := _spend("mark")
	if cost != "":
		return _fail(cost)
	_marks[target.id] = true
	_hurt(target, "torso", 1)
	deeds.record("marked", actions_taken, {"actor": hero_id, "target": target.id, "target_kind": target.kind, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	if not target.is_alive():
		_marks.erase(target.id)
		_on_killed(target, hero_id)
	return {"ok": true, "reason": ""}


## Breaker: the next blow that lands on you before your next action loses hold_value.
func _act_hold() -> Dictionary:
	if not hero_effects.has("verb:hold"):
		return _fail("not_learned")
	var cost := _spend("hold")
	if cost != "":
		return _fail(cost)
	_hold = hold_value
	return {"ok": true, "reason": ""}


## Artificer: strip a part from a prop or a wounded enemy beside you. Once a target.
func _salvage(target_id: String) -> Dictionary:
	if not hero_effects.has("verb:salvage"):
		return _fail("not_learned")
	var at := Vector2i(-1, -1)
	if props.has(target_id):
		at = props[target_id]["pos"]
	elif actors.has(target_id):
		var enemy: TacticsActor = actors[target_id]
		if enemy.team != TacticsActor.TEAM_ENEMY or not enemy.is_alive() or not _is_wounded(enemy):
			return _fail("nothing_to_salvage")
		at = enemy.pos
	else:
		return _fail("nothing_to_salvage")
	if not TileGrid.is_adjacent(hero().pos, at):
		return _fail("out_of_reach")
	if _salvaged.has(target_id):
		return _fail("already_salvaged")
	var cost := _spend("salvage")
	if cost != "":
		return _fail(cost)
	_salvaged[target_id] = true
	_scrap += 1
	deeds.record("salvaged", actions_taken, {"actor": hero_id, "target": target_id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	return {"ok": true, "reason": ""}


# --- enemies ------------------------------------------------------------------------------

func _advance() -> void:
	var guard := 0
	while outcome == OUTCOME_ONGOING and guard < 10000:
		guard += 1
		var next_id := current()
		if next_id == "":
			return
		if next_id == hero_id:
			if _restored_at != hero().next_at:
				_restored_at = hero().next_at
				energy = mini(max_energy, energy + energy_restored)
			return
		var actor: TacticsActor = actors[next_id]
		_execute(actor)
		if outcome != OUTCOME_ONGOING:
			return
		actor.next_at += delay(actor)
		if actor.is_alive():
			_plan(actor)


func _execute(actor: TacticsActor) -> void:
	var it := intent_of(actor.id)
	match str(it.get("kind", "")):
		"melee":
			var target: TacticsActor = actors.get(str(it["target"]))
			if target != null and target.is_alive() and TileGrid.is_adjacent(actor.pos, target.pos):
				actor.attacks_made += 1
				_hit(actor, target, str(it["part"]), int(it["damage"]))
			elif target != null:
				_step_toward(actor, target.pos)
		"ranged":
			actor.attacks_made += 1
			for tile: Vector2i in it["tiles"]:
				var victim: TacticsActor = actors.get(occupant(tile))
				if victim != null and victim != actor:
					_hit(actor, victim, str(it["part"]), int(it["damage"]))
				else:
					deeds.record("enemy_missed", actions_taken, {"actor": actor.id, "credit": DeedLog.CREDIT_NONE})
		"move":
			var goal: Vector2i = it["goal"]
			_step_toward(actor, goal)
			if bool(it.get("lured", false)) and (actor.pos == goal or TileGrid.is_adjacent(actor.pos, goal)):
				deeds.record("lured", actions_taken, {"actor": hero_id, "target": actor.id, "target_kind": actor.kind, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
				_lure = Vector2i(-1, -1)


## Shows this enemy's next action.
func _plan(actor: TacticsActor) -> void:
	var h := hero()
	var part := "torso"
	if not actor.aim_parts.is_empty():
		part = actor.aim_parts[actor.attacks_made % actor.aim_parts.size()]
		var aimed := h.body.part(part)
		if aimed != null and aimed.is_crippled():
			part = "torso"
	var damage := actor.strike + damage_bonus
	if actor.has_tag("hunts_sound") and _lure != Vector2i(-1, -1):
		intents[actor.id] = {"kind": "move", "goal": _lure, "lured": true, "step": _next_step(actor, _lure)}
	elif TileGrid.is_adjacent(actor.pos, h.pos):
		intents[actor.id] = {"kind": "melee", "target": hero_id, "part": part, "damage": damage}
	elif actor.has_tag("ranged") and TileGrid.distance(actor.pos, h.pos) <= THROW_RANGE and grid.can_see(actor.pos, h.pos):
		intents[actor.id] = {"kind": "ranged", "tiles": [h.pos], "part": part, "damage": damage}
	else:
		intents[actor.id] = {"kind": "move", "goal": h.pos, "lured": false, "step": _next_step(actor, h.pos)}


## Moves are harmless, so they follow the hero at once; attacks stay as shown.
func _refresh_moves() -> void:
	for actor_id: String in intents:
		var actor: TacticsActor = actors.get(actor_id)
		if actor != null and actor.is_alive() and str(intents[actor_id]["kind"]) == "move":
			_plan(actor)


func _next_step(actor: TacticsActor, goal: Vector2i) -> Vector2i:
	var occupied := {}
	for other_id: String in actors:
		var other: TacticsActor = actors[other_id]
		if other.is_alive() and other != actor:
			occupied[other.pos] = true
	for prop_id: String in props:
		occupied[props[prop_id]["pos"]] = true
	var steps := grid.path(actor.pos, goal, occupied, occupied.has(goal))
	return steps[0] if not steps.is_empty() else actor.pos


func _step_toward(actor: TacticsActor, goal: Vector2i) -> void:
	if TileGrid.is_adjacent(actor.pos, goal) and occupant(goal) != "":
		return
	var step := _next_step(actor, goal)
	if step != actor.pos and occupant(step) == "":
		actor.pos = step


## Noise draws sound hunters to the tile.
func _noise(at: Vector2i) -> void:
	var any := false
	for actor_id: String in actors:
		var a: TacticsActor = actors[actor_id]
		if a.is_alive() and a.has_tag("hunts_sound") and a.team == TacticsActor.TEAM_ENEMY:
			any = true
	if not any:
		return
	if at == hero().pos:
		_lure = Vector2i(-1, -1)
	else:
		_lure = at
	for actor_id: String in actors:
		var a: TacticsActor = actors[actor_id]
		if a.is_alive() and a.has_tag("hunts_sound") and str(intent_of(a.id).get("kind", "")) == "move":
			_plan(a)


func _hit(actor: TacticsActor, victim: TacticsActor, part: String, damage: int) -> void:
	if victim.id == hero_id and _hold > 0:
		damage = maxi(0, damage - _hold)
		_hold = 0
	var hit := _hurt(victim, part, damage)
	deeds.record("enemy_struck", actions_taken, {"actor": actor.id, "target": victim.id, "target_kind": victim.kind, "part": hit, "damage": damage, "credit": DeedLog.CREDIT_NONE})
	if not victim.is_alive():
		_on_killed(victim, actor.id)


# --- shared ----------------------------------------------------------------------------------

func _hurt(victim: TacticsActor, part_id: String, amount: int) -> String:
	var target_id := part_id if victim.body.has_part(part_id) else victim.body.default_target()
	var part := victim.body.part(target_id)
	if victim.id == hero_id and part.vital and amount > 0 and part.hp - amount <= 0 and not at_deaths_door():
		part.hp = 1
		part.wounds.append(WOUND_DEATHS_DOOR)
		deeds.record("deaths_door", actions_taken, {"actor": victim.id, "part": target_id, "credit": DeedLog.CREDIT_NONE})
		return target_id
	return victim.body.take_damage(target_id, amount)


func _hit_bonus(target: TacticsActor) -> int:
	var bonus := 0
	if _marks.has(target.id):
		_marks.erase(target.id)
		bonus += 2
	if _scrap > 0:
		_scrap -= 1
		bonus += 2
	return bonus


func _spend(action: String) -> String:
	var cost := int(COSTS.get(action, 0))
	if cost > max_cast:
		return "too_costly_for_your_soul"
	if energy < cost:
		return "not_enough_energy"
	energy -= cost
	return ""


func _is_wounded(a: TacticsActor) -> bool:
	for part_id: String in a.body.parts:
		var p: BodyPart = a.body.parts[part_id]
		if p.hp < p.max_hp:
			return true
	return false


func _effect_mod(name: String) -> int:
	var total := 0
	for tag in hero_effects:
		var bits := tag.split(":")
		if bits.size() == 2 and bits[0] == name and bits[1].is_valid_int():
			total += int(bits[1])
	return total


func _use_skill(skill: String) -> void:
	skill_uses[skill] = mini(3, int(skill_uses.get(skill, 0)) + 1)


func _on_killed(victim: TacticsActor, killer_id: String) -> void:
	intents.erase(victim.id)
	var source := _source if killer_id == hero_id else ""
	deeds.record("killed", actions_taken, {
		"actor": killer_id, "target": victim.id, "target_kind": victim.kind, "source": source,
		"credit": DeedLog.CREDIT_PLAYER if killer_id == hero_id else DeedLog.CREDIT_NONE,
	})
	if victim.id == hero_id:
		outcome = OUTCOME_DEFEAT
		return
	for actor_id: String in actors:
		var a: TacticsActor = actors[actor_id]
		if a.team == TacticsActor.TEAM_ENEMY and a.is_alive():
			return
	victory_source = source
	outcome = OUTCOME_VICTORY


func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
