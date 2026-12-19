class_name Encounter
extends RefCounted
## One fight, Darkest Dungeon style but deterministic. Deterministic: the same setup
## and the same action trace always produce the same deeds.
##
## Sides: slots 0-3 are your side (slot 3 is rank 1, nearest the enemy), slots 4-7
## are theirs (slot 4 is their rank 1). Nobody crosses to the other side.
##
## Rounds: everyone acts once per round in speed order (turn_order()). Every enemy
## shows its next attack; each shown attack lands before your next turn. An enemy
## plans its next attack straight after it acts. In an ambush you act last in round 1.
##
## Noise: strikes and thrown noisemakers are loud; footsteps and guarding are quiet.
## Noise re-aims sound hunters' shown attacks at once; the lure is spent when they swing.
##
## Death's Door: the first blow that would destroy the hero's head or torso leaves
## it at 1 hp instead. Any later blow to a vital part at Death's Door kills.

const ACTIONS_PER_TURN := 1
const NOISE_THROW_RANGE := 5
const BLEED_ROUNDS := 2

const OUTCOME_ONGOING := ""
const OUTCOME_VICTORY := "victory"
const OUTCOME_DEFEAT := "defeat"
const OUTCOME_RETREAT := "retreat"

const WOUND_DEATHS_DOOR := "deaths_door"

var id: String
var line := CombatLine.new()
var combatants: Dictionary = {}  # id -> Combatant, insertion order = resolution order
var props: Dictionary = {}  # id -> Prop
var hero_id: String = ""
var intents: Dictionary = {}  # actor id -> Intent
var deeds: DeedLog
var rng: RngStreams
var turn := 1
var actions_left := ACTIONS_PER_TURN
var practice := false
var resonance := 0
var noisemakers := 2
var outcome := OUTCOME_ONGOING
## Low light: the enemy acts first in round 1.
var ambush := false
## High Resonance: every enemy attack hits this much harder.
var damage_bonus := 0

## Extra actions this hero has earned, such as "cast_sound".
var granted_actions: PackedStringArray = []

var _braced := false
var _last_noise_slot := -1
var _last_noise_by_player := false
var _echo_slot := -1  # Borrowed Peal: must be reclaimed before casting again
var _sheltered_id := ""  # Lantern Ribs: the ally carried inside the hero
var _silence_slot := -1  # Hush Orchard: the silent zone
var _silence_store := 0
var _used_once: Dictionary = {}
var _queue: Array = []  # ids still to act this round, in order


func _init(encounter_id: String = "enc", streams: RngStreams = null) -> void:
	id = encounter_id
	deeds = DeedLog.new(encounter_id)
	rng = streams if streams != null else RngStreams.new(0)


# --- setup -------------------------------------------------------------------

func add_combatant(c: Combatant, slot: int, depth: int = CombatLine.FRONT) -> bool:
	if not line.place(c.id, slot, depth):
		return false
	c.slot = slot
	c.depth = depth
	combatants[c.id] = c
	if c.team == Combatant.TEAM_PLAYER:
		hero_id = c.id
	return true


func add_prop(p: Prop) -> bool:
	if not line.place(p.id, p.slot, p.depth):
		return false
	props[p.id] = p
	return true


## Call once after setup: shows the first enemy attacks and runs the round up to
## the hero's first turn.
func start() -> void:
	for actor_id: String in combatants:
		var actor: Combatant = combatants[actor_id]
		if actor.team == Combatant.TEAM_ENEMY and actor.is_alive():
			_plan_for(actor, 1)
	_queue = Array(turn_order())
	_advance()


## Who acts this round, fastest first. The hero wins ties. In round 1 the hero
## acts first (you see them coming), unless it is an ambush: then the hero acts last.
func turn_order() -> PackedStringArray:
	var actors: Array = []
	for actor_id: String in combatants:
		var c: Combatant = combatants[actor_id]
		if c.is_alive() and (c.team == Combatant.TEAM_PLAYER or c.team == Combatant.TEAM_ENEMY):
			actors.append(c)
	var index := {}
	for i in actors.size():
		index[actors[i].id] = i
	var hero_key := _hero_order_key()
	actors.sort_custom(func(a: Combatant, b: Combatant) -> bool:
		var sa: int = hero_key if a.id == hero_id else a.speed * 2
		var sb: int = hero_key if b.id == hero_id else b.speed * 2
		if sa != sb:
			return sa > sb
		return index[a.id] < index[b.id])
	var out := PackedStringArray()
	for c: Combatant in actors:
		out.append(c.id)
	return out


func _hero_order_key() -> int:
	if turn == 1:
		return -999 if ambush else 999
	return hero().speed * 2 + 1


## Actors still to act this round, the next one first.
func queue() -> PackedStringArray:
	return PackedStringArray(_queue)


func is_hero_turn() -> bool:
	return outcome == OUTCOME_ONGOING and not _queue.is_empty() and _queue[0] == hero_id


static func hero_rank(slot: int) -> int:
	return 4 - slot


static func enemy_rank(slot: int) -> int:
	return slot - 3


static func on_hero_side(slot: int) -> bool:
	return slot >= 0 and slot <= 3


func at_deaths_door() -> bool:
	for part_id: String in hero().body.parts:
		if (hero().body.parts[part_id] as BodyPart).wounds.has(WOUND_DEATHS_DOOR):
			return true
	return false


func hero() -> Combatant:
	return combatants.get(hero_id)


func intent_of(actor_id: String) -> Intent:
	return intents.get(actor_id)


# --- player actions ----------------------------------------------------------

## Performs one player action. Returns {"ok": bool, "reason": String}.
## Actions: move{slot,depth}, strike{slot,part}, throw_noise{slot}, guard{slot}, brace.
## Earned: cast_sound{slot}, shelter_swarm{slot}, plant_silence (need granted_actions).
func act(action: Dictionary) -> Dictionary:
	if outcome != OUTCOME_ONGOING:
		return _fail("encounter_over")
	if not is_hero_turn():
		return _fail("not_your_turn")
	var was_braced := _braced
	_braced = false
	var result: Dictionary
	match str(action.get("type", "")):
		"move":
			result = _act_move(int(action["slot"]), int(action.get("depth", CombatLine.FRONT)))
		"strike":
			result = _act_strike(int(action["slot"]), str(action.get("part", "torso")))
		"throw_noise":
			result = _act_throw_noise(int(action["slot"]))
		"guard":
			result = _act_guard(int(action["slot"]))
		"brace":
			_braced = true
			result = {"ok": true, "reason": ""}
		"cast_sound":
			result = _act_cast_sound(int(action["slot"]))
		"shelter_swarm":
			result = _act_shelter_swarm(int(action["slot"]))
		"plant_silence":
			result = _act_plant_silence()
		_:
			result = _fail("unknown_action")
	if result["ok"]:
		_finish_hero_turn()
	else:
		_braced = was_braced
	return result


func retreat() -> void:
	if outcome == OUTCOME_ONGOING:
		outcome = OUTCOME_RETREAT
		deeds.record("retreated", turn, {"actor": hero_id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})


## Pass: the hero does nothing this turn (Darkest Dungeon's skip).
func end_turn() -> void:
	if not is_hero_turn():
		return
	_braced = false
	_finish_hero_turn()


func _finish_hero_turn() -> void:
	if outcome != OUTCOME_ONGOING:
		return
	_queue.pop_front()
	actions_left = 0
	_advance()


## Runs enemy turns in order until it is the hero's turn or the fight ends.
func _advance() -> void:
	var guard := 0
	while outcome == OUTCOME_ONGOING and guard < 1000:
		guard += 1
		if _queue.is_empty():
			_end_round()
			if outcome != OUTCOME_ONGOING:
				return
			_queue = Array(turn_order())
			continue
		var next_id: String = _queue[0]
		if next_id == hero_id:
			actions_left = ACTIONS_PER_TURN
			return
		_queue.pop_front()
		var actor: Combatant = combatants.get(next_id)
		if actor == null or not actor.is_alive():
			continue
		var intent: Intent = intents.get(next_id)
		if intent != null and intent.kind == Intent.ATTACK:
			_resolve_attack(actor, intent)
		if outcome != OUTCOME_ONGOING:
			return
		if actor.is_alive():
			_plan_for(actor, turn + 1)


func _end_round() -> void:
	for actor_id: String in combatants:
		var c: Combatant = combatants[actor_id]
		if not c.is_alive() or c.bleeding.is_empty():
			continue
		for part_id: String in c.bleeding.keys():
			_hurt(c, part_id, 1)
			deeds.record("bled", turn, {"actor": c.id, "target": c.id, "target_kind": c.kind, "part": part_id, "credit": DeedLog.CREDIT_NONE})
			c.bleeding[part_id] = int(c.bleeding[part_id]) - 1
			if int(c.bleeding[part_id]) <= 0:
				c.bleeding.erase(part_id)
			if not c.is_alive():
				_on_killed(c, c.id, DeedLog.CREDIT_NONE)
				break
		if outcome != OUTCOME_ONGOING:
			return
	_last_noise_slot = -1
	_last_noise_by_player = false
	turn += 1


# --- action handlers -----------------------------------------------------------

func _act_move(slot: int, depth: int) -> Dictionary:
	var h := hero()
	if not h.body.can_walk():
		return _fail("cannot_walk")
	if absi(slot - h.slot) > 1:
		return _fail("out_of_reach")
	if not on_hero_side(slot):
		return _fail("enemy_side")
	var from_slot := h.slot
	if not line.move(h.id, slot, depth):
		return _fail("cell_blocked")
	h.slot = slot
	h.depth = depth
	if _echo_slot == slot:
		_echo_slot = -1
		deeds.record("reclaimed_echo", turn, {"actor": h.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	if _silence_slot == from_slot and slot != from_slot:
		_release_silence()
	_retarget_trackers()
	return {"ok": true, "reason": ""}


## Strike: from your rank 1 or 2, at their rank 1 or 2.
func _act_strike(slot: int, part: String) -> Dictionary:
	var h := hero()
	if hero_rank(h.slot) > 2:
		return _fail("wrong_rank")
	if enemy_rank(slot) < 1 or enemy_rank(slot) > 2:
		return _fail("out_of_reach")
	var target_id := line.first_in_slot(slot)
	var target: Combatant = combatants.get(target_id)
	if target == null or target.team != Combatant.TEAM_ENEMY:
		return _fail("no_enemy_there")
	var part_hit := _hurt(target, part, h.attack_damage)
	deeds.record("hero_struck", turn, {
		"actor": h.id, "target": target.id, "target_kind": target.kind, "part": part_hit,
		"credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate",
	})
	_make_noise(h.slot, true)
	if not target.is_alive():
		_on_killed(target, h.id, DeedLog.CREDIT_PLAYER)
	return {"ok": true, "reason": ""}


func _act_throw_noise(slot: int) -> Dictionary:
	var h := hero()
	if noisemakers <= 0:
		return _fail("no_noisemakers")
	if not CombatLine.in_bounds(slot, CombatLine.FRONT) or absi(slot - h.slot) > NOISE_THROW_RANGE:
		return _fail("out_of_reach")
	noisemakers -= 1
	_make_noise(slot, true)
	return {"ok": true, "reason": ""}


## Step in front of an ally: the ally drops to the back of its slot, the hero takes the front.
func _act_guard(slot: int) -> Dictionary:
	var h := hero()
	if not h.body.can_walk():
		return _fail("cannot_walk")
	if absi(slot - h.slot) > 1:
		return _fail("out_of_reach")
	var ally: Combatant = combatants.get(line.occupant(slot, CombatLine.FRONT))
	if ally == null or ally.team != Combatant.TEAM_ALLY:
		return _fail("no_ally_there")
	if not line.is_free(slot, CombatLine.BACK):
		return _fail("cell_blocked")
	line.move(ally.id, slot, CombatLine.BACK)
	ally.depth = CombatLine.BACK
	line.remove(h.id)
	line.place(h.id, slot, CombatLine.FRONT)
	h.slot = slot
	h.depth = CombatLine.FRONT
	_retarget_trackers()
	return {"ok": true, "reason": ""}


# --- earned actions ----------------------------------------------------------------

func is_echo_pending() -> bool:
	return _echo_slot >= 0


func echo_slot() -> int:
	return _echo_slot


func silence_slot() -> int:
	return _silence_slot


func silence_store() -> int:
	return _silence_store


func sheltered_id() -> String:
	return _sheltered_id


func _require(action: String) -> String:
	if not granted_actions.has(action):
		return "not_learned"
	return ""


## Borrowed Peal: the sound of your next action comes from a chosen slot. You must
## walk to that slot to reclaim the echo before casting again.
func _act_cast_sound(slot: int) -> Dictionary:
	var missing := _require("cast_sound")
	if missing != "":
		return _fail(missing)
	if _echo_slot >= 0:
		return _fail("echo_not_reclaimed")
	var h := hero()
	if not on_hero_side(slot):
		return _fail("enemy_side")  # you must be able to walk to the echo to reclaim it
	_echo_slot = slot
	deeds.record("cast_sound", turn, {"actor": h.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	_make_noise(slot, true)
	return {"ok": true, "reason": ""}


## Lantern Ribs: open your ribs to carry an adjacent light-bearing ally. It is safe
## inside you, and you now shine: light hunters come for you instead.
func _act_shelter_swarm(slot: int) -> Dictionary:
	var missing := _require("shelter_swarm")
	if missing != "":
		return _fail(missing)
	if _sheltered_id != "":
		return _fail("already_sheltering")
	var h := hero()
	if absi(slot - h.slot) > 1:
		return _fail("out_of_reach")
	var ally: Combatant = null
	for depth in [CombatLine.FRONT, CombatLine.BACK]:
		var candidate: Combatant = combatants.get(line.occupant(slot, depth))
		if candidate != null and candidate.team == Combatant.TEAM_ALLY and candidate.has_tag("warm_light"):
			ally = candidate
	if ally == null:
		return _fail("no_light_there")
	line.remove(ally.id)
	_sheltered_id = ally.id
	ally.slot = -1
	if not h.tags.has("warm_light"):
		h.tags.append("warm_light")
	deeds.record("sheltered", turn, {
		"actor": h.id, "target": ally.id, "target_kind": ally.kind,
		"credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate",
	})
	_retarget_light_hunters()
	return {"ok": true, "reason": ""}


## Hush Orchard: plant a silent zone on your slot, once per fight. Hits aimed into it
## are stored, then released on both neighbouring slots when you step out.
## Inside it, sound cannot lure anything.
func _act_plant_silence() -> Dictionary:
	var missing := _require("plant_silence")
	if missing != "":
		return _fail(missing)
	if _used_once.has("plant_silence"):
		return _fail("once_per_fight")
	_used_once["plant_silence"] = true
	_silence_slot = hero().slot
	_silence_store = 0
	deeds.record("planted_silence", turn, {"actor": hero_id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	return {"ok": true, "reason": ""}


func _release_silence() -> void:
	var zone := _silence_slot
	var stored := _silence_store
	_silence_slot = -1
	_silence_store = 0
	if stored <= 0:
		return
	for slot in [zone - 1, zone + 1]:
		if not CombatLine.in_bounds(slot, CombatLine.FRONT):
			continue
		var target: Combatant = combatants.get(line.first_in_slot(slot))
		if target == null or target.team != Combatant.TEAM_ENEMY:
			continue
		var part_hit := _hurt(target, "torso", stored)
		deeds.record("silence_released", turn, {
			"actor": hero_id, "target": target.id, "target_kind": target.kind, "part": part_hit,
			"damage": stored, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate",
		})
		if not target.is_alive():
			_on_killed(target, hero_id, DeedLog.CREDIT_PLAYER)


func _retarget_light_hunters() -> void:
	for actor_id: String in intents:
		var actor: Combatant = combatants[actor_id]
		var intent: Intent = intents[actor_id]
		if actor.has_tag("hunts_light") and intent.cause == Intent.CAUSE_PREFERENCE:
			intent.target_slot = _preferred_target_slot(actor)
			intent.intended_victim_id = line.first_in_slot(intent.target_slot)


# --- enemies ---------------------------------------------------------------------

## Sound-hunting enemies re-aim at the newest sound at once, so the telegraph
## always shows where the hit will land.
func _make_noise(slot: int, by_player: bool) -> void:
	if slot == _silence_slot:
		return  # nothing can be lured by sound inside the silent zone
	_last_noise_slot = slot
	_last_noise_by_player = by_player
	for actor_id: String in intents:
		var actor: Combatant = combatants[actor_id]
		if not actor.has_tag("hunts_sound"):
			continue
		var intent: Intent = intents[actor_id]
		if intent.kind != Intent.ATTACK:
			continue
		if intent.target_slot != slot:
			intent.target_slot = slot
			intent.intended_victim_id = line.first_in_slot(slot)
		intent.cause = Intent.CAUSE_PLAYER_NOISE if by_player else Intent.CAUSE_PREFERENCE


## Shows this actor's next attack. Preference only: a lure is spent once it lands.
func _plan_for(actor: Combatant, for_round: int) -> void:
	var intent := Intent.new()
	intent.actor_id = actor.id
	intent.kind = Intent.ATTACK
	intent.damage = actor.attack_damage + damage_bonus
	intent.target_slot = _preferred_target_slot(actor)
	intent.cause = Intent.CAUSE_PREFERENCE
	if not actor.aim_parts.is_empty():
		intent.target_part = actor.aim_parts[(for_round - 1) % actor.aim_parts.size()]
		var aimed := hero().body.part(intent.target_part)
		if aimed != null and aimed.is_crippled():
			intent.target_part = "torso"  # a crippled limb is no longer a target: they go for the body
	intent.intended_victim_id = line.first_in_slot(intent.target_slot)
	intents[actor.id] = intent


## Wardens are drawn to warm light first, then to the hero.
func _preferred_target_slot(actor: Combatant) -> int:
	if actor.has_tag("hunts_light"):
		for other_id: String in combatants:
			var other: Combatant = combatants[other_id]
			if other.is_alive() and other.has_tag("warm_light") and other.slot >= 0:
				return other.slot
	return hero().slot


## Trackers re-aim at the hero's new slot as soon as the hero moves, so the
## telegraph on screen is always what will happen.
func _retarget_trackers() -> void:
	for actor_id: String in intents:
		var actor: Combatant = combatants.get(actor_id)
		var intent: Intent = intents[actor_id]
		if actor != null and actor.has_tag("tracks_hero") and intent.kind == Intent.ATTACK:
			intent.target_slot = hero().slot
			intent.intended_victim_id = hero_id


func _resolve_attack(actor: Combatant, intent: Intent) -> void:
	var credit := DeedLog.CREDIT_PLAYER if intent.cause == Intent.CAUSE_PLAYER_NOISE else DeedLog.CREDIT_NONE
	if actor.has_tag("tracks_hero") and hero().is_alive():
		intent.target_slot = hero().slot  # trackers follow the hero; you cannot sidestep them
	if intent.target_slot == _silence_slot:
		_silence_store += intent.damage
		deeds.record("impact_stored", turn, {"actor": actor.id, "damage": intent.damage, "credit": DeedLog.CREDIT_NONE})
		return
	var victim_id := line.first_in_slot(intent.target_slot)
	if victim_id == "":
		deeds.record("enemy_missed", turn, {"actor": actor.id, "credit": DeedLog.CREDIT_NONE})
		return
	if props.has(victim_id):
		var prop: Prop = props[victim_id]
		prop.state["struck"] = int(prop.state.get("struck", 0)) + 1
		var type := "lured_strike" if credit == DeedLog.CREDIT_PLAYER else "prop_struck"
		deeds.record(type, turn, {
			"actor": actor.id, "target": prop.id, "target_kind": prop.kind,
			"credit": credit, "intent": "deliberate" if credit == DeedLog.CREDIT_PLAYER else "accident",
		})
		return
	var victim: Combatant = combatants[victim_id]
	var damage := intent.damage
	if victim.id == hero_id and _braced:
		damage = int(floor(damage / 2.0))
	var part_hit := _hurt(victim, intent.target_part, damage)
	if actor.has_tag("causes_bleed") and damage > 0 and victim.is_alive():
		victim.bleeding[part_hit] = BLEED_ROUNDS
	deeds.record("enemy_struck", turn, {
		"actor": actor.id, "target": victim.id, "target_kind": victim.kind, "part": part_hit,
		"damage": damage, "credit": DeedLog.CREDIT_NONE,
	})
	var meant_for: Combatant = combatants.get(intent.intended_victim_id)
	if victim.id == hero_id and meant_for != null and meant_for.team == Combatant.TEAM_ALLY:
		deeds.record("intercepted", turn, {
			"actor": hero_id, "target": meant_for.id, "target_kind": meant_for.kind,
			"attacker": actor.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate",
		})
	if not victim.is_alive():
		_on_killed(victim, actor.id, DeedLog.CREDIT_NONE)


## All damage to a combatant goes through here. Returns the part hit.
func _hurt(victim: Combatant, part_id: String, amount: int) -> String:
	var target_id := part_id if victim.body.has_part(part_id) else victim.body.default_target()
	var part := victim.body.part(target_id)
	if victim.id == hero_id and part.vital and part.hp - amount <= 0 and not at_deaths_door():
		part.hp = 1
		part.wounds.append(WOUND_DEATHS_DOOR)
		deeds.record("deaths_door", turn, {"actor": victim.id, "part": target_id, "credit": DeedLog.CREDIT_NONE})
		return target_id
	return victim.body.take_damage(target_id, amount)


## When an enemy falls, those behind step forward to fill the gap.
func _close_ranks() -> void:
	var enemies: Array = []
	for actor_id: String in combatants:
		var c: Combatant = combatants[actor_id]
		if c.team == Combatant.TEAM_ENEMY and c.is_alive() and c.depth == CombatLine.FRONT:
			enemies.append(c)
	enemies.sort_custom(func(a: Combatant, b: Combatant) -> bool: return a.slot < b.slot)
	var next_slot := 4
	for c: Combatant in enemies:
		while next_slot < c.slot and not line.is_free(next_slot, CombatLine.FRONT):
			next_slot += 1
		if next_slot < c.slot:
			line.move(c.id, next_slot, CombatLine.FRONT)
			c.slot = next_slot
		next_slot = c.slot + 1


func _on_killed(victim: Combatant, killer_id: String, credit: String) -> void:
	line.remove(victim.id)
	intents.erase(victim.id)
	deeds.record("killed", turn, {
		"actor": killer_id, "target": victim.id, "target_kind": victim.kind,
		"credit": credit, "intent": "deliberate" if credit == DeedLog.CREDIT_PLAYER else "accident",
	})
	if victim.id == hero_id:
		outcome = OUTCOME_DEFEAT
		return
	for other_id: String in combatants:
		var other: Combatant = combatants[other_id]
		if other.team == Combatant.TEAM_ENEMY and other.is_alive():
			if victim.team == Combatant.TEAM_ENEMY:
				_close_ranks()
			return
	outcome = OUTCOME_VICTORY


func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
