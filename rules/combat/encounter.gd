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
## The hero reached the far end of the line and slipped through.
const OUTCOME_PASSED := "passed"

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
## If true, reaching the last slot ends the fight as OUTCOME_PASSED.
var allow_pass := true
var outcome := OUTCOME_ONGOING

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
## Earned: cast_sound{slot}, shelter_swarm{slot}, plant_silence (need granted_actions).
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
		"cast_sound":
			result = _act_cast_sound(int(action["slot"]))
		"shelter_swarm":
			result = _act_shelter_swarm(int(action["slot"]))
		"plant_silence":
			result = _act_plant_silence()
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
	if allow_pass and slot == CombatLine.SLOT_COUNT - 1 and outcome == OUTCOME_ONGOING:
		outcome = OUTCOME_PASSED
		deeds.record("slipped_past", turn, {"actor": h.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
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
	if not CombatLine.in_bounds(slot, CombatLine.FRONT) or absi(slot - h.slot) > NOISE_THROW_RANGE:
		return _fail("out_of_reach")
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
		var part_hit := target.body.take_damage("torso", stored)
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
		if not actor.aim_parts.is_empty():
			intent.target_part = actor.aim_parts[(turn - 1) % actor.aim_parts.size()]
			var aimed := hero().body.part(intent.target_part)
			if aimed != null and aimed.is_crippled():
				intent.target_part = "torso"  # a crippled limb is no longer a target: they go for the body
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
