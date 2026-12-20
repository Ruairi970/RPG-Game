class_name Expedition
extends RefCounted
## One outing into the district with one hero, Darkest Dungeon style: a stacked
## pack of provisions and loot, a light meter, curios, and Resonance as pressure.
##
## Light: starts at LIGHT_MAX, -1 per room entered; a torch restores TORCH_LIGHT.
## At 0 you are in the dark: every fight is an ambush (you act last in round 1).
## Resonance: +1 per room, +1 per fight round, +3 for breaking away. At
## RESONANCE_DANGER or more, enemy attacks hit 1 harder. A static tonic lowers it.

const LIGHT_MAX := 4
const TORCH_LIGHT := 2
const RESONANCE_DANGER := 8
const TONIC_RELIEF := 3
const BREAK_AWAY_RESONANCE := 3
const VICTORY_LOOT := 2
const STATUS_OUT := "out"
const STATUS_HOME := "home"
const STATUS_DEAD := "dead"

var id: String
var district: District
var room_id := District.ENTRY
var previous_room := District.ENTRY
var pack := Inventory.new()
var light := LIGHT_MAX
var resonance := 0
var status := STATUS_OUT
var effects: PackedStringArray = []  # from the depot, e.g. divert_patrol, reed_bridge
var bridge_ready := false
var bridged := false
var patrol_diverted := false
var speaker_used := false
## Experience and skill uses earned outside fights, collected by the campaign.
var xp_pending := 0
var skill_pending: Dictionary = {}
## The hero's effect tags (creator choices, awakening, techniques).
var hero_effects: PackedStringArray = []
var moulted := false
var journal: PackedStringArray = []


func _init(expedition_id: String = "exp", district_state: District = null, depot_effects: PackedStringArray = [], provisions: Dictionary = {}) -> void:
	id = expedition_id
	district = district_state if district_state != null else District.new()
	effects = depot_effects
	bridge_ready = effects.has("reed_bridge")
	for item: String in provisions:
		pack.add(item, int(provisions[item]))


## Applies the hero's creator effects. Call once, right after creating the expedition.
func apply_hero(effects_in: PackedStringArray) -> void:
	hero_effects = effects_in
	pack.capacity = Inventory.SLOTS + _mod("pack")
	light = clampi(LIGHT_MAX + _mod("light"), 0, LIGHT_MAX + 1)


func _mod(name: String) -> int:
	var total := 0
	for tag in hero_effects:
		var bits := tag.split(":")
		if bits.size() == 2 and bits[0] == name and bits[1].is_valid_int():
			total += int(bits[1])
	return total


func room() -> Dictionary:
	return district.room(room_id)


func count(item: String) -> int:
	return pack.count(item)


func is_dark() -> bool:
	return light <= 0


## What the next fight is like, from light and Resonance.
func fight_options() -> Dictionary:
	return {
		"ambush": is_dark() and not hero_effects.has("no_ambush"),
		"damage_bonus": 1 if resonance >= RESONANCE_DANGER else 0,
	}


## Exits from the current room with whether each is passable now and why not.
func exits() -> Array:
	var out: Array = []
	for exit: Dictionary in district.exits(room_id):
		var blocked := _blocked_reason(exit)
		out.append({"room": exit["room"], "requires": exit["requires"], "blocked": blocked})
	return out


func _blocked_reason(exit: Dictionary) -> String:
	match str(exit["requires"]):
		"reed_bridge":
			if not bridged and not bridge_ready:
				return "too deep to cross without a reed bridge"
		"shortcut":
			if hero_effects.has("shortcut_both_ways"):
				return ""
			if not district.shortcut_open and room_id != "overpass":
				return "chained from the other side"
			if not district.shortcut_open and room_id == "overpass":
				return "chained: unchain it first"
	return ""


## Moves to a neighbouring room. Returns {"ok", "reason", "encounter"}; a non-empty
## encounter id means a fight starts on arrival.
func move_to(target: String) -> Dictionary:
	if status != STATUS_OUT:
		return {"ok": false, "reason": "not_out", "encounter": ""}
	for exit: Dictionary in exits():
		if exit["room"] != target:
			continue
		if exit["blocked"] != "":
			return {"ok": false, "reason": exit["blocked"], "encounter": ""}
		if exit["requires"] == "reed_bridge" and not bridged:
			bridge_ready = false
			bridged = true
			journal.append("You lay the reed bridge across the flooded track.")
		previous_room = room_id
		room_id = target
		resonance += 1
		light = maxi(0, light - 1)
		if light == 0:
			journal.append("Your light is out. Anything here will see you first.")
		var encounter := district.encounter_of(target)
		if target == "patrol_hall" and patrol_diverted:
			encounter = ""
			journal.append("The hall is empty: the patrol went after the speaker.")
		return {"ok": true, "reason": "", "encounter": encounter}
	return {"ok": false, "reason": "no_passage", "encounter": ""}


## Picks up loose salvage. Takes what fits; the rest stays on the floor.
func take_salvage() -> String:
	var left := district.salvage_left(room_id)
	if left <= 0:
		return "nothing_here"
	var taken := mini(left, pack.room_for(Inventory.SALVAGE))
	if taken <= 0:
		return "pack_full"
	pack.add(Inventory.SALVAGE, taken)
	_take_from_room(taken)
	journal.append("Took %d salvage." % taken)
	return ""


func _take_from_room(amount: int) -> void:
	var from_floor := mini(amount, int(district.dropped.get(room_id, 0)))
	if from_floor > 0:
		district.dropped[room_id] = int(district.dropped[room_id]) - from_floor
	district.looted[room_id] = int(district.looted.get(room_id, 0)) + amount - from_floor


## Loot that does not fit is left on this room's floor for later.
func _gain_salvage(amount: int) -> void:
	var left := pack.add(Inventory.SALVAGE, amount)
	if left > 0:
		district.dropped[room_id] = int(district.dropped.get(room_id, 0)) + left
		journal.append("Your pack is full: %d salvage left on the floor here." % left)


## Throws out a whole stack. Salvage stays on this room's floor; provisions are lost.
func drop_slot(index: int) -> String:
	var slot := pack.drop_slot(index)
	if slot.is_empty():
		return "no_such_slot"
	if slot["item"] == Inventory.SALVAGE:
		district.dropped[room_id] = int(district.dropped.get(room_id, 0)) + int(slot["n"])
	journal.append("Dropped %d %s." % [int(slot["n"]), Inventory.NAMES.get(slot["item"], slot["item"])])
	return ""


## Searches this room's curio, bare-handed (item "") or with a provision.
func use_curio(item: String, body: Body) -> String:
	var curio := district.curio_of(room_id)
	if curio.is_empty():
		return "nothing_to_search"
	var with_item := item != ""
	if with_item and str(curio.get("with", "")) != item:
		return "no_effect"
	if with_item and count(item) <= 0:
		return "not_carried"
	var outcome: Dictionary = curio["item"] if with_item else curio["bare"]
	journal.append("%s: %s" % [curio["name"], outcome["text"]])
	if outcome.get("blocked", false):
		return ""
	if with_item and not curio.get("keeps", false) and not (item == Inventory.CROWBAR and hero_effects.has("unbreaking_crowbar")):
		pack.remove(item)
	if with_item:
		skill_pending["mechanics"] = int(skill_pending.get("mechanics", 0)) + 1
	district.searched[room_id] = true
	var salvage := int(outcome.get("salvage", 0))
	if salvage > 0 and is_dark():
		salvage += 1  # Darkest Dungeon: the dark hides more
	if salvage > 0:
		_gain_salvage(salvage)
	if outcome.has("wound") and not (room_id == "tunnel" and hero_effects.has("safe_cables")):
		body.take_damage(str(outcome["wound"][0]), int(outcome["wound"][1]))
	resonance += int(outcome.get("resonance", 0))
	xp_pending += int(outcome.get("xp", 0))
	return ""


func use_torch() -> String:
	if light >= LIGHT_MAX:
		return "already_bright"
	if not pack.remove(Inventory.TORCH):
		return "no_torch"
	light = mini(LIGHT_MAX, light + TORCH_LIGHT)
	journal.append("You light a torch.")
	return ""


func use_tonic() -> String:
	if resonance <= 0:
		return "no_resonance"
	if not pack.remove(Inventory.TONIC):
		return "no_tonic"
	resonance = maxi(0, resonance - TONIC_RELIEF)
	journal.append("The static tonic quiets the System's hum.")
	return ""


func open_sluice() -> String:
	if not room().get("objective", false):
		return "no_sluice_here"
	if district.sluice_open:
		return "already_open"
	district.sluice_open = true
	_gain_salvage(District.OBJECTIVE_REWARD)
	xp_pending += 6
	journal.append("The sluice groans open. The line drains. (+%d salvage)" % District.OBJECTIVE_REWARD)
	return ""


func unchain_shortcut() -> String:
	if room_id != "overpass":
		return "no_chain_here"
	if district.shortcut_open:
		return "already_open"
	district.shortcut_open = true
	journal.append("You unchain the overpass gate. The concourse is one step away now, for good.")
	return ""


## Signal Loft: from the Signal Box, the depot's relay drives the station speaker,
## which draws the Maintenance Hall patrol away for this expedition. Once.
func trigger_speaker() -> String:
	if not effects.has("divert_patrol"):
		return "no_signal_loft"
	if room_id != "signal_box":
		return "no_speaker_here"
	if speaker_used:
		return "already_used"
	speaker_used = true
	patrol_diverted = true
	resonance += 1
	journal.append("Static, then a station chime far away. The hounds go after it.")
	return ""


## Heals the worst-hurt part by 2 and pulls the hero back from Death's Door.
func use_bandage(body: Body) -> String:
	if count(Inventory.BANDAGE) <= 0:
		return "no_bandage"
	var worst: BodyPart = null
	for part_id: String in body.parts:
		var part: BodyPart = body.parts[part_id]
		if part.hp < part.max_hp and (worst == null or part.hp < worst.hp):
			worst = part
	if worst == null:
		return "not_hurt"
	pack.remove(Inventory.BANDAGE)
	worst.hp = mini(worst.max_hp, worst.hp + 2 + _mod("bandage"))
	skill_pending["first_aid"] = int(skill_pending.get("first_aid", 0)) + 1
	for part_id: String in body.parts:
		var part: BodyPart = body.parts[part_id]
		if part.wounds.has(Encounter.WOUND_DEATHS_DOOR):
			part.wounds.remove_at(part.wounds.find(Encounter.WOUND_DEATHS_DOOR))
	journal.append("Bandaged %s." % worst.id)
	return ""


## Applies a finished fight. Returns a short line for the log.
func resolve_fight(encounter: Encounter) -> String:
	resonance += encounter.turn
	var room_name := str(room()["name"])
	match encounter.outcome:
		Encounter.OUTCOME_VICTORY:
			district.cleared[room_id] = true
			_gain_salvage(VICTORY_LOOT)
			return "You won in %s. (+%d salvage)" % [room_name, VICTORY_LOOT]
		Encounter.OUTCOME_RETREAT:
			resonance += BREAK_AWAY_RESONANCE + _mod("breakaway")
			var dropped := ""
			if not pack.slots.is_empty():
				dropped = str(pack.slots[-1]["item"])
				pack.remove(dropped)
			room_id = previous_room
			return "You broke away back to %s%s." % [district.room(room_id)["name"], ", dropping a %s" % Inventory.NAMES.get(dropped, dropped) if dropped != "" else ""]
		Encounter.OUTCOME_DEFEAT:
			status = STATUS_DEAD
			pack.slots.clear()
			return "You died in %s. Everything you carried is lost." % room_name
	return ""


func go_home() -> String:
	if room_id != District.ENTRY:
		return "not_at_gate"
	status = STATUS_HOME
	return ""


func carried_salvage() -> int:
	return count(Inventory.SALVAGE)
