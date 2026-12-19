class_name GameSession
extends RefCounted
## The M2 play flow, with no UI: fight in the bell orchard, receive an offer built
## from what you did, then fight again straight away to try the new power.
## The graybox scene only reads this object and forwards input to it.

const STATE_FIGHT := "fight"
const STATE_OFFER := "offer"
const STATE_TRIAL := "trial"
const STATE_DONE := "done"

var state := STATE_FIGHT
var seed_value: int
var db: ContentDB
var engine: OfferEngine
var streams: RngStreams
var hero: Hero
var encounter: Encounter
var offer: Dictionary = {}
## What the last finished fight meant: outcome, player-credited deeds, evidence keys.
var last_report: Dictionary = {}
var chosen_evolution := ""


func _init(seed_number: int = 42) -> void:
	seed_value = seed_number
	db = ContentDB.load_default()
	engine = OfferEngine.new(db)
	reset()


func reset() -> void:
	streams = RngStreams.new(seed_value)
	hero = Hero.new("hero", "Survivor")
	offer = {}
	last_report = {}
	chosen_evolution = ""
	_begin_fight("orchard_1", STATE_FIGHT)


func act(action: Dictionary) -> Dictionary:
	if state != STATE_FIGHT and state != STATE_TRIAL:
		return {"ok": false, "reason": "not_in_a_fight"}
	var result := encounter.act(action)
	_check_finished()
	return result


func end_turn() -> void:
	if state != STATE_FIGHT and state != STATE_TRIAL:
		return
	encounter.end_turn()
	_check_finished()


func retreat() -> void:
	if state != STATE_FIGHT and state != STATE_TRIAL:
		return
	encounter.retreat()
	_check_finished()


func choose(evolution_id: String) -> bool:
	if state != STATE_OFFER:
		return false
	if not hero.accept(offer["id"], evolution_id):
		return false
	chosen_evolution = evolution_id
	_begin_fight("orchard_2", STATE_TRIAL)
	return true


## Keep the offer for later and fight again without a new power.
func defer() -> void:
	if state != STATE_OFFER:
		return
	hero.defer()
	_begin_fight("orchard_2", STATE_TRIAL)


## Actions the hero can take right now, base plus earned.
func available_actions() -> PackedStringArray:
	return hero.available_actions(db)


func _begin_fight(encounter_id: String, new_state: String) -> void:
	encounter = Scenarios.bell_orchard(encounter_id, seed_value)
	var earned := PackedStringArray()
	for action in hero.available_actions(db):
		if not Hero.BASE_ACTIONS.has(action):
			earned.append(action)
	encounter.granted_actions = earned
	state = new_state


func _check_finished() -> void:
	if encounter.outcome == Encounter.OUTCOME_ONGOING:
		return
	hero.evidence.absorb(encounter.deeds, encounter.practice, encounter.resonance)
	var credited: Array = []
	for deed in encounter.deeds.entries:
		if deed["credit"] == DeedLog.CREDIT_PLAYER:
			credited.append(deed)
	last_report = {
		"encounter": encounter.id,
		"outcome": encounter.outcome,
		"credited_deeds": credited,
		"evidence": hero.evidence.snapshot(),
	}
	if encounter.outcome == Encounter.OUTCOME_DEFEAT:
		state = STATE_DONE  # death ends the run; heirs come later
	elif state == STATE_FIGHT:
		offer = hero.open_offer(engine, streams.stream("offer"))
		state = STATE_OFFER
	else:
		state = STATE_DONE
