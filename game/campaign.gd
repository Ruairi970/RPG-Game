class_name Campaign
extends RefCounted
## The M3 loop with no UI: prepare at the depot, explore the district, fight,
## come home, rebuild, go again. Screens only read this and forward input.

const STATE_DEPOT := "depot"
const STATE_DISTRICT := "district"
const STATE_FIGHT := "fight"
const STATE_OFFER := "offer"

const PACK_CHOICES: PackedStringArray = [Expedition.ITEM_BANDAGE, Expedition.ITEM_NOISEMAKER]
const DEFAULT_PACK: PackedStringArray = ["bandage", "noisemaker", "noisemaker"]
const MAX_MILESTONES := 2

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
var prep_pack: PackedStringArray = DEFAULT_PACK.duplicate()
var survivors_arrived := 1
## Every deed the hero's evidence came from, by id, so an offer can name them.
var deed_archive: Dictionary = {}
## Short lines for the player, newest last.
var journal: PackedStringArray = []


func _init(seed_number: int = 42) -> void:
	seed_value = seed_number
	db = ContentDB.load_default()
	engine = OfferEngine.new(db)
	streams = RngStreams.new(seed_value)
	settlement = Settlement.new()
	district = District.new()
	hero = Hero.new("hero_1", "Survivor 1")
	_say("SYSTEM ONLINE. Sound attracts the flooded. Open the sluice at the far end of the line.")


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


## Choose what to carry. Supplies take pack slots that salvage would otherwise use.
func set_pack(items: PackedStringArray) -> String:
	if state != STATE_DEPOT:
		return "not_at_depot"
	if items.size() > Expedition.PACK_SLOTS:
		return "too_many_items"
	for item in items:
		if not PACK_CHOICES.has(item):
			return "unknown_item"
	prep_pack = items.duplicate()
	return ""


func depart() -> String:
	if state != STATE_DEPOT:
		return "not_at_depot"
	settlement.expeditions_started += 1
	expedition = Expedition.new("exp_%d" % settlement.expeditions_started, district, settlement.powered_effects(), prep_pack)
	state = STATE_DISTRICT
	_say("You set out (expedition %d). Carrying: %s." % [settlement.expeditions_started, ", ".join(prep_pack)])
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
	state = STATE_DEPOT
	if hero.milestone < MAX_MILESTONES and offer.is_empty():
		offer = hero.open_offer(engine, streams.stream("offer"))
		state = STATE_OFFER
		_say("SYSTEM: Your conduct has been noted.")
	return ""


# --- fight -----------------------------------------------------------------------------

func act(action: Dictionary) -> Dictionary:
	if state != STATE_FIGHT:
		return {"ok": false, "reason": "not_in_a_fight"}
	var result := encounter.act(action)
	_check_fight()
	return result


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


# --- offer -----------------------------------------------------------------------------

func choose(evolution_id: String) -> bool:
	if state != STATE_OFFER or not hero.accept(offer["id"], evolution_id):
		return false
	_say("You became something new: %s." % db.evolutions[evolution_id].display_name)
	offer = {}
	state = STATE_DEPOT
	return true


func defer_offer() -> void:
	if state != STATE_OFFER:
		return
	hero.defer()
	state = STATE_DEPOT


# --- saves -----------------------------------------------------------------------------

## Saves at home only: hero, settlement, district and RNG.
func save(path: String) -> Error:
	if state != STATE_DEPOT and state != STATE_OFFER:
		return ERR_BUSY
	return SaveStore.write_json(path, {
		"version": SaveStore.VERSION,
		"hero": hero.to_dict(),
		"rng": streams.to_dict(),
		"settlement": settlement.to_dict(),
		"district": district.to_dict(),
		"campaign": {
			"seed": seed_value, "state": state, "offer": offer.duplicate(true),
			"prep_pack": Array(prep_pack), "survivors_arrived": survivors_arrived,
			"deeds": deed_archive.duplicate(true),
		},
	})


## Loads a campaign. A version 1 save (hero only) migrates into a fresh depot and district.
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
		campaign.state = str(meta.get("state", STATE_DEPOT))
		campaign.offer = (meta.get("offer", {}) as Dictionary).duplicate(true)
		campaign.prep_pack = PackedStringArray(meta.get("prep_pack", Array(DEFAULT_PACK)))
		campaign.survivors_arrived = int(meta.get("survivors_arrived", 1))
		campaign.deed_archive = (meta.get("deeds", {}) as Dictionary).duplicate(true)
	campaign.journal = PackedStringArray(["Save loaded."])
	return {"ok": true, "campaign": campaign}


# --- internals -------------------------------------------------------------------------

func _start_fight(scenario_id: String) -> void:
	encounter = Scenarios.build(scenario_id, "%s:%s" % [expedition.id, expedition.room_id], seed_value, hero.body)
	encounter.noisemakers = expedition.count(Expedition.ITEM_NOISEMAKER)
	encounter.resonance = expedition.resonance
	var earned := PackedStringArray()
	for action in hero.available_actions(db):
		if not Hero.BASE_ACTIONS.has(action):
			earned.append(action)
	encounter.granted_actions = earned
	state = STATE_FIGHT
	_say("A fight starts in %s." % expedition.room()["name"])


func _check_fight() -> void:
	if encounter.outcome == Encounter.OUTCOME_ONGOING:
		return
	var used := expedition.count(Expedition.ITEM_NOISEMAKER) - encounter.noisemakers
	for i in used:
		expedition.pack.remove_at(expedition.pack.find(Expedition.ITEM_NOISEMAKER))
	for deed: Dictionary in encounter.deeds.entries:
		deed_archive[str(deed["id"])] = deed.duplicate()
	hero.evidence.absorb(encounter.deeds, encounter.practice, encounter.resonance)
	_say(expedition.resolve_fight(encounter))
	if expedition.status == Expedition.STATUS_DEAD:
		_on_death()
	else:
		state = STATE_DISTRICT


func _on_death() -> void:
	settlement.memorial.append({"name": hero.display_name, "evolutions": Array(hero.evolutions), "expedition": expedition.id})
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
	return problem


func _say(line: String) -> void:
	if line != "":
		journal.append(line)
