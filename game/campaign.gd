class_name Campaign
extends RefCounted
## The loop with no UI: provision at the depot, explore the district, fight, come
## home, rebuild, go again. Screens only read this and forward input.
##
## Growth, Path of Dragons style: deeds, victories and discoveries give experience.
## Levels come often and add a little. Skill Selections come only at milestone
## levels, wherever you are when you reach them (after the fight, if in one).

const STATE_DEPOT := "depot"
const STATE_DISTRICT := "district"
const STATE_FIGHT := "fight"
const STATE_OFFER := "offer"

const XP_PER_EVIDENCE := 1
const XP_VICTORY := 4

var state := STATE_DEPOT
var seed_value: int
var db: ContentDB
var engine: OfferEngine
var streams: RngStreams
var settlement: Settlement
var district: District
var hero: Hero
var expedition: Expedition
var encounter: Encounter
var offer: Dictionary = {}
## Provisions bought for the next expedition: item -> count. Already paid for.
var provisions: Dictionary = {}
var survivors_arrived := 1
## Every deed the hero's evidence came from, by id, so an offer can name them.
var deed_archive: Dictionary = {}
## Short lines for the player, newest last.
var journal: PackedStringArray = []

var _resume_state := STATE_DEPOT


func _init(seed_number: int = 42) -> void:
	seed_value = seed_number
	db = ContentDB.load_default()
	engine = OfferEngine.new(db)
	streams = RngStreams.new(seed_value)
	settlement = Settlement.new()
	district = District.new()
	hero = Hero.new("hero_1", "Survivor 1")
	_say("SYSTEM ONLINE. Every person on Earth was given the same System. What you do with it is yours.")
	_say("Sound attracts the flooded. Open the sluice at the far end of the line.")


# --- depot -------------------------------------------------------------------------

func build(structure_id: String, plot: int) -> String:
	return _depot_only(func() -> String: return settlement.build(structure_id, plot))


func move_structure(from_plot: int, to_plot: int) -> String:
	return _depot_only(func() -> String: return settlement.move(from_plot, to_plot))


func reclaim(plot: int) -> String:
	return _depot_only(func() -> String: return settlement.reclaim(plot))


func rest() -> String:
	if state != STATE_DEPOT:
		return "not_at_depot"
	hero.rest()
	_say("You rest at the depot. Wounds close; crippled limbs heal with scars.")
	return ""


## Buys one provision from the depot provisioner, if it fits in the pack.
func buy(item: String) -> String:
	if state != STATE_DEPOT:
		return "not_at_depot"
	if not Settlement.PRICES.has(item):
		return "not_sold"
	var price: int = Settlement.PRICES[item]
	if settlement.salvage < price:
		return "not_enough_salvage"
	var trial := prep_pack()
	if trial.add(item, 1) > 0:
		return "pack_full"
	settlement.salvage -= price
	provisions[item] = int(provisions.get(item, 0)) + 1
	return ""


## Returns a provision before leaving, for a full refund.
func unbuy(item: String) -> String:
	if state != STATE_DEPOT:
		return "not_at_depot"
	if int(provisions.get(item, 0)) <= 0:
		return "not_bought"
	provisions[item] = int(provisions[item]) - 1
	if provisions[item] == 0:
		provisions.erase(item)
	settlement.salvage += int(Settlement.PRICES[item])
	return ""


## The pack as it will be at departure.
func prep_pack() -> Inventory:
	var inv := Inventory.new()
	for item: String in Inventory.STACK:
		if provisions.has(item):
			inv.add(item, int(provisions[item]))
	return inv


func depart() -> String:
	if state != STATE_DEPOT:
		return "not_at_depot"
	settlement.expeditions_started += 1
	var ordered := {}
	for item: String in Inventory.STACK:
		if provisions.has(item):
			ordered[item] = provisions[item]
	expedition = Expedition.new("exp_%d" % settlement.expeditions_started, district, settlement.powered_effects(), ordered)
	provisions = {}
	state = STATE_DISTRICT
	_say("You set out (expedition %d)." % settlement.expeditions_started)
	return ""


# --- district ------------------------------------------------------------------------

func go(room_id: String) -> String:
	if state != STATE_DISTRICT:
		return "not_exploring"
	var result := expedition.move_to(room_id)
	_flush_expedition_journal()
	if not result["ok"]:
		return result["reason"]
	_say("You enter %s." % expedition.room()["name"])
	if result["encounter"] != "":
		_start_fight(result["encounter"])
	return ""


func take_salvage() -> String:
	return _district_only(func() -> String: return expedition.take_salvage())


## Searches the room's curio, bare-handed (item "") or with a provision.
func search(item: String = "") -> String:
	return _district_only(func() -> String: return expedition.use_curio(item, hero.body))


func drop(slot_index: int) -> String:
	return _district_only(func() -> String: return expedition.drop_slot(slot_index))


func light_torch() -> String:
	return _district_only(func() -> String: return expedition.use_torch())


func drink_tonic() -> String:
	return _district_only(func() -> String: return expedition.use_tonic())


func open_sluice() -> String:
	return _district_only(func() -> String: return expedition.open_sluice())


func unchain_shortcut() -> String:
	return _district_only(func() -> String: return expedition.unchain_shortcut())


func trigger_speaker() -> String:
	return _district_only(func() -> String: return expedition.trigger_speaker())


func bandage() -> String:
	return _district_only(func() -> String: return expedition.use_bandage(hero.body))


func go_home() -> String:
	if state != STATE_DISTRICT:
		return "not_exploring"
	var problem := expedition.go_home()
	if problem != "":
		return problem
	var carried := expedition.carried_salvage()
	if settlement.resolve_return(expedition.id, carried):
		_say("Home. You bank %d salvage (depot now has %d)." % [carried, settlement.salvage])
	var leftovers := expedition.pack.slots.size() - (1 if carried > 0 else 0)
	if leftovers > 0:
		_say("Unused provisions go to the depot's survivors.")
	state = STATE_DEPOT
	return ""


# --- fight -----------------------------------------------------------------------------

func act(action: Dictionary) -> Dictionary:
	if state != STATE_FIGHT:
		return {"ok": false, "reason": "not_in_a_fight"}
	var result := encounter.act(action)
	_check_fight()
	return result


## Pass the turn.
func end_turn() -> void:
	if state != STATE_FIGHT:
		return
	encounter.end_turn()
	_check_fight()


func break_away() -> void:
	if state != STATE_FIGHT:
		return
	encounter.retreat()
	_check_fight()


# --- skill selection -------------------------------------------------------------------

func choose(evolution_id: String) -> bool:
	if state != STATE_OFFER or not hero.accept(offer["id"], evolution_id):
		return false
	_say("SYSTEM: Skill acquired: %s." % db.evolutions[evolution_id].display_name)
	offer = {}
	state = _resume_state
	_maybe_open_selection()
	return true


## Keep the selection for later; reopen it with open_selection().
func defer_offer() -> void:
	if state != STATE_OFFER:
		return
	hero.defer()
	state = _resume_state


## The milestone level the open or next Skill Selection belongs to.
func milestone_level() -> int:
	var index := clampi(hero.milestone - 1, 0, Hero.SKILL_MILESTONES.size() - 1)
	return Hero.SKILL_MILESTONES[index]


func open_selection() -> String:
	if state != STATE_DEPOT and state != STATE_DISTRICT:
		return "busy"
	if offer.is_empty():
		return "nothing_pending"
	_resume_state = state
	state = STATE_OFFER
	return ""


# --- saves -----------------------------------------------------------------------------

## Saves at home only: hero, settlement, district, provisions and RNG.
func save(path: String) -> Error:
	if state != STATE_DEPOT and not (state == STATE_OFFER and _resume_state == STATE_DEPOT):
		return ERR_BUSY
	return SaveStore.write_json(path, {
		"version": SaveStore.VERSION,
		"hero": hero.to_dict(),
		"rng": streams.to_dict(),
		"settlement": settlement.to_dict(),
		"district": district.to_dict(),
		"campaign": {
			"seed": seed_value, "offer": offer.duplicate(true),
			"provisions": provisions.duplicate(), "survivors_arrived": survivors_arrived,
			"deeds": deed_archive.duplicate(true),
		},
	})


## Loads a campaign at the depot. A version 1 save (hero only) migrates into a
## fresh depot and district.
static func load_from(path: String) -> Dictionary:
	var raw := SaveStore.read_json(path)
	if not raw["ok"]:
		return raw
	var data: Dictionary = raw["data"]
	var meta: Dictionary = data.get("campaign", {})
	var campaign := Campaign.new(int(meta.get("seed", 42)))
	campaign.hero = Hero.from_dict(data["hero"])
	campaign.streams = RngStreams.from_dict(data["rng"])
	if data.has("settlement"):
		campaign.settlement = Settlement.from_dict(data["settlement"])
		campaign.district = District.from_dict(data.get("district", {}))
		campaign.offer = (meta.get("offer", {}) as Dictionary).duplicate(true)
		for item: String in meta.get("provisions", {}):
			campaign.provisions[item] = int(meta["provisions"][item])
		campaign.survivors_arrived = int(meta.get("survivors_arrived", 1))
		campaign.deed_archive = (meta.get("deeds", {}) as Dictionary).duplicate(true)
	campaign.state = STATE_DEPOT
	campaign.journal = PackedStringArray(["Save loaded."])
	return {"ok": true, "campaign": campaign}


# --- internals -------------------------------------------------------------------------

func _start_fight(scenario_id: String) -> void:
	var options := expedition.fight_options()
	encounter = Scenarios.build(scenario_id, "%s:%s" % [expedition.id, expedition.room_id], seed_value, hero.body, options)
	encounter.noisemakers = expedition.count(Inventory.NOISEMAKER)
	encounter.resonance = expedition.resonance
	var earned := PackedStringArray()
	for action in hero.available_actions(db):
		if not Hero.BASE_ACTIONS.has(action):
			earned.append(action)
	encounter.granted_actions = earned
	state = STATE_FIGHT
	var notes: PackedStringArray = []
	if options["ambush"]:
		notes.append("in the dark they strike first")
	if int(options["damage_bonus"]) > 0:
		notes.append("Resonance sharpens every blow")
	_say("A fight starts in %s%s." % [expedition.room()["name"], (": " + ", ".join(notes)) if not notes.is_empty() else ""])
	_check_fight()  # an ambush can end it before you act


func _check_fight() -> void:
	if encounter.outcome == Encounter.OUTCOME_ONGOING:
		return
	var used := expedition.count(Inventory.NOISEMAKER) - encounter.noisemakers
	if used > 0:
		expedition.pack.remove(Inventory.NOISEMAKER, used)
	for deed: Dictionary in encounter.deeds.entries:
		deed_archive[str(deed["id"])] = deed.duplicate()
	var before := _evidence_total()
	hero.evidence.absorb(encounter.deeds, encounter.practice, encounter.resonance)
	var xp := (_evidence_total() - before) * XP_PER_EVIDENCE
	if encounter.outcome == Encounter.OUTCOME_VICTORY:
		xp += XP_VICTORY
	_say(expedition.resolve_fight(encounter))
	if expedition.status == Expedition.STATUS_DEAD:
		_on_death()
		return
	state = STATE_DISTRICT
	_award(xp)


func _evidence_total() -> int:
	var total := 0
	var snap := hero.evidence.snapshot()
	for key: String in snap:
		total += hero.evidence.total(key)
	return total


func _award(amount: int) -> void:
	if amount <= 0:
		return
	_say("+%d experience." % amount)
	for new_level in hero.gain_xp(amount):
		_say("SYSTEM: Level %d. Your body hardens (+1 torso)." % new_level)
	_maybe_open_selection()


## Opens the next Skill Selection if a milestone level is due and nothing blocks it.
func _maybe_open_selection() -> void:
	if state == STATE_FIGHT or state == STATE_OFFER or not offer.is_empty():
		return
	if hero.selections_due() <= 0:
		return
	offer = hero.open_offer(engine, streams.stream("offer"))
	_resume_state = state
	state = STATE_OFFER
	_say("SYSTEM: Level %d milestone. Skill Selection available." % milestone_level())


func _on_death() -> void:
	settlement.memorial.append({"name": hero.display_name, "level": hero.level, "evolutions": Array(hero.evolutions), "expedition": expedition.id})
	settlement.resolve_return(expedition.id, 0)
	survivors_arrived += 1
	hero = Hero.new("hero_%d" % survivors_arrived, "Survivor %d" % survivors_arrived)
	offer = {}
	state = STATE_DEPOT
	_say("%s's name goes on the memorial wall. A new survivor arrives at the depot." % settlement.memorial[-1]["name"])


func _flush_expedition_journal() -> void:
	for line in expedition.journal:
		_say(line)
	expedition.journal.clear()


func _depot_only(step: Callable) -> String:
	if state != STATE_DEPOT:
		return "not_at_depot"
	return step.call()


func _district_only(step: Callable) -> String:
	if state != STATE_DISTRICT:
		return "not_exploring"
	var problem: String = step.call()
	_flush_expedition_journal()
	if problem == "" and expedition.xp_pending > 0:
		var xp := expedition.xp_pending
		expedition.xp_pending = 0
		_award(xp)
	return problem


func _say(line: String) -> void:
	if line != "":
		journal.append(line)
