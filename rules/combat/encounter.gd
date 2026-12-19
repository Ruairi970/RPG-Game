class_name Encounter
extends RefCounted
## One fight on the side-view line. Deterministic: the same setup and the same
## action trace always produce the same deeds.
##
## Turn: the player spends ACTIONS_PER_TURN actions, then end_turn() resolves every
## telegraphed enemy intent in order and plans the next ones.
##
## Noise: strikes and thrown noisemakers are loud; careful footsteps and guarding
## are quiet. Traits such as "Loud" will change that later.

const ACTIONS_PER_TURN := 2
const NOISE_THROW_RANGE := 5

const OUTCOME_ONGOING := ""
const OUTCOME_VICTORY := "victory"
const OUTCOME_DEFEAT := "defeat"
const OUTCOME_RETREAT := "retreat"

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

var _braced := false
var _last_noise_slot := -1
var _last_noise_by_player := false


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


## Call once after setup so the first enemy intents are visible.
func start() -> void:
	_plan_intents()


func hero() -> Combatant:
	return combatants.get(hero_id)


func intent_of(actor_id: String) -> Intent:
	return intents.get(actor_id)


# --- player actions ----------------------------------------------------------

## Performs one player action. Returns {"ok": bool, "reason": String}.
## Actions: move{slot,depth}, strike{slot,part}, throw_noise{slot}, guard{slot}, brace.
func act(action: Dictionary) -> Dictionary:
	if outcome != OUTCOME_ONGOING:
		return _fail("encounter_over")
	if actions_left <= 0:
		return _fail("no_actions_left")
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
		_:
			result = _fail("unknown_action")
	if result["ok"]:
		actions_left -= 1
	return result


func retreat() -> void:
	if outcome == OUTCOME_ONGOING:
		outcome = OUTCOME_RETREAT
		deeds.record("retreated", turn, {"actor": hero_id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})


## Resolves all enemy intents, then telegraphs the next ones.
func end_turn() -> void:
	if outcome != OUTCOME_ONGOING:
		return
	for actor_id: String in combatants:
		var actor: Combatant = combatants[actor_id]
		if actor.team != Combatant.TEAM_ENEMY or not actor.is_alive():
			continue
		var intent: Intent = intents.get(actor_id)
		if intent != null and intent.kind == Intent.ATTACK:
			_resolve_attack(actor, intent)
		if outcome != OUTCOME_ONGOING:
			return
	_last_noise_slot = -1
	_last_noise_by_player = false
	_braced = false
	turn += 1
	actions_left = ACTIONS_PER_TURN
	_plan_intents()


# --- action handlers -----------------------------------------------------------

func _act_move(slot: int, depth: int) -> Dictionary:
	var h := hero()
	if not h.body.can_walk():
		return _fail("cannot_walk")
	if absi(slot - h.slot) > 1:
		return _fail("out_of_reach")
	if not line.move(h.id, slot, depth):
		return _fail("cell_blocked")
	h.slot = slot
	h.depth = depth
	return {"ok": true, "reason": ""}


func _act_strike(slot: int, part: String) -> Dictionary:
	var h := hero()
	if absi(slot - h.slot) > 1:
		return _fail("out_of_reach")
	var target_id := line.first_in_slot(slot)
	var target: Combatant = combatants.get(target_id)
	if target == null or target.team != Combatant.TEAM_ENEMY:
		return _fail("no_enemy_there")
	var part_hit := target.body.take_damage(part, h.attack_damage)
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
	return {"ok": true, "reason": ""}


# --- enemies ---------------------------------------------------------------------

## Sound-hunting enemies re-aim at the newest sound at once, so the telegraph
## always shows where the hit will land.
func _make_noise(slot: int, by_player: bool) -> void:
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


func _plan_intents() -> void:
	intents.clear()
	for actor_id: String in combatants:
		var actor: Combatant = combatants[actor_id]
		if actor.team != Combatant.TEAM_ENEMY or not actor.is_alive():
			continue
		var intent := Intent.new()
		intent.actor_id = actor.id
		intent.kind = Intent.ATTACK
		intent.damage = actor.attack_damage
		intent.target_slot = _preferred_target_slot(actor)
		intent.cause = Intent.CAUSE_PREFERENCE
		if actor.has_tag("hunts_sound") and _last_noise_slot >= 0:
			intent.target_slot = _last_noise_slot
			if _last_noise_by_player:
				intent.cause = Intent.CAUSE_PLAYER_NOISE
		intent.intended_victim_id = line.first_in_slot(intent.target_slot)
		intents[actor.id] = intent


## Wardens are drawn to warm light first, then to the hero.
func _preferred_target_slot(actor: Combatant) -> int:
	if actor.has_tag("hunts_light"):
		for other_id: String in combatants:
			var other: Combatant = combatants[other_id]
			if other.is_alive() and other.has_tag("warm_light"):
				return other.slot
	return hero().slot


func _resolve_attack(actor: Combatant, intent: Intent) -> void:
	var credit := DeedLog.CREDIT_PLAYER if intent.cause == Intent.CAUSE_PLAYER_NOISE else DeedLog.CREDIT_NONE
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
	var part_hit := victim.body.take_damage(intent.target_part, damage)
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


func _on_killed(victim: Combatant, killer_id: String, credit: String) -> void:
	line.remove(victim.id)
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
			return
	outcome = OUTCOME_VICTORY


func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
