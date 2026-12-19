class_name Expedition
extends RefCounted
## One outing into the district with one hero. Tracks where you are, what you
## carry, Resonance, and the depot effects you brought along.
##
## Resonance: +1 per room entered, +1 per fight turn, +3 for breaking away from a
## fight. Every RESONANCE_HUNTER_STEP points adds a hunter to the next fight
## (planned for M4); it also amplifies evidence already in M1.

const PACK_SLOTS := 6
const BREAK_AWAY_RESONANCE := 3
const ITEM_SALVAGE := "salvage"
const ITEM_BANDAGE := "bandage"
const ITEM_NOISEMAKER := "noisemaker"
const STATUS_OUT := "out"
const STATUS_HOME := "home"
const STATUS_DEAD := "dead"

var id: String
var district: District
var room_id := District.ENTRY
var previous_room := District.ENTRY
var pack: PackedStringArray = []
var resonance := 0
var status := STATUS_OUT
var effects: PackedStringArray = []  # from the depot, e.g. divert_patrol, reed_bridge
var bridge_ready := false
var bridged := false
var patrol_diverted := false
var speaker_used := false
var journal: PackedStringArray = []


func _init(expedition_id: String = "exp", district_state: District = null, depot_effects: PackedStringArray = [], packed: PackedStringArray = []) -> void:
	id = expedition_id
	district = district_state if district_state != null else District.new()
	effects = depot_effects
	bridge_ready = effects.has("reed_bridge")
	pack = packed.slice(0, PACK_SLOTS)


func room() -> Dictionary:
	return district.room(room_id)


func free_slots() -> int:
	return PACK_SLOTS - pack.size()


func count(item: String) -> int:
	return Array(pack).count(item)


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
		var encounter := district.encounter_of(target)
		if target == "patrol_hall" and patrol_diverted:
			encounter = ""
			journal.append("The hall is empty: the patrol went after the speaker.")
		return {"ok": true, "reason": "", "encounter": encounter}
	return {"ok": false, "reason": "no_passage", "encounter": ""}


func take_salvage() -> String:
	var left := district.salvage_left(room_id)
	if left <= 0:
		return "nothing_here"
	if free_slots() <= 0:
		return "pack_full"
	var taken := mini(left, free_slots())
	for i in taken:
		pack.append(ITEM_SALVAGE)
	district.looted[room_id] = int(district.looted.get(room_id, 0)) + taken
	journal.append("Took %d salvage." % taken)
	return ""


func open_sluice() -> String:
	if not room().get("objective", false):
		return "no_sluice_here"
	if district.sluice_open:
		return "already_open"
	district.sluice_open = true
	var reward := mini(District.OBJECTIVE_REWARD, free_slots())
	for i in reward:
		pack.append(ITEM_SALVAGE)
	journal.append("The sluice groans open. The line drains. (+%d salvage)" % reward)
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


func use_bandage(body: Body) -> String:
	if count(ITEM_BANDAGE) <= 0:
		return "no_bandage"
	var worst: BodyPart = null
	for part_id: String in body.parts:
		var part: BodyPart = body.parts[part_id]
		if part.hp < part.max_hp and (worst == null or part.hp < worst.hp):
			worst = part
	if worst == null:
		return "not_hurt"
	pack.remove_at(pack.find(ITEM_BANDAGE))
	worst.hp = mini(worst.max_hp, worst.hp + 2)
	journal.append("Bandaged %s." % worst.id)
	return ""


## Applies a finished fight. Returns a short line for the log.
func resolve_fight(encounter: Encounter) -> String:
	resonance += encounter.turn
	var room_name := str(room()["name"])
	match encounter.outcome:
		Encounter.OUTCOME_VICTORY:
			district.cleared[room_id] = true
			return "You cleared %s." % room_name
		Encounter.OUTCOME_PASSED:
			return "You slipped through %s." % room_name
		Encounter.OUTCOME_RETREAT:
			resonance += BREAK_AWAY_RESONANCE
			var dropped := ""
			if not pack.is_empty():
				dropped = pack[pack.size() - 1]
				pack.remove_at(pack.size() - 1)
			room_id = previous_room
			return "You broke away back to %s%s." % [district.room(room_id)["name"], ", dropping %s" % dropped if dropped != "" else ""]
		Encounter.OUTCOME_DEFEAT:
			status = STATUS_DEAD
			pack.clear()
			return "You died in %s. Everything you carried is lost." % room_name
	return ""


func go_home() -> String:
	if room_id != District.ENTRY:
		return "not_at_gate"
	status = STATUS_HOME
	return ""


func carried_salvage() -> int:
	return count(ITEM_SALVAGE)
