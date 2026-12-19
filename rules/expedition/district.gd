class_name District
extends RefCounted
## A hand-built district: rooms joined by passages, explored side-on.
## Layout is authored here; what the player changed (loot taken, rooms cleared,
## shortcuts opened) persists between expeditions.
##
##   gate - concourse - platform(bell orchard) - patrol_hall(hounds) - conservatory(sluice)
##              |   \                                                   /      |
##        ticket_hall  flooded_track ~~~(needs reed bridge)~~~ tunnel -       overpass
##              |                                                              |
##        signal_box                         overpass ==(shortcut, opened from overpass)== concourse

const ROOMS := {
	"gate": {"name": "Depot Gate", "text": "The tram depot's gate. Go home from here.", "salvage": 0},
	"concourse": {"name": "Flooded Concourse", "text": "Emergency lights hum under ankle-deep water.", "salvage": 1},
	"ticket_hall": {"name": "Ticket Hall", "text": "Shuttered kiosks. Someone left in a hurry.", "salvage": 2},
	"signal_box": {"name": "Signal Box", "text": "A dead switchboard and a working station speaker.", "salvage": 2},
	"platform": {"name": "Platform 2: Bell Orchard", "text": "Bronze bells hang from fruit trees above the rails.", "salvage": 0, "encounter": "bell_orchard"},
	"patrol_hall": {"name": "Maintenance Hall", "text": "Rail hounds patrol between the lockers.", "salvage": 1, "encounter": "patrol_hall"},
	"flooded_track": {"name": "Flooded Track", "text": "Deep black water over the rails. Too deep to wade.", "salvage": 0},
	"tunnel": {"name": "Service Tunnel", "text": "Quiet. Cables run along the wall.", "salvage": 1},
	"conservatory": {"name": "Conservatory Sluice", "text": "The sluice gate that drains the line. Opening it is the objective.", "salvage": 0, "objective": true},
	"overpass": {"name": "Overpass", "text": "A footbridge back over the concourse. The gate is chained from this side.", "salvage": 1},
}

## [a, b, requirement]. "" = open. "reed_bridge" = needs a bridge this expedition.
## "shortcut" = locked until opened from the overpass, then open for good.
const PASSAGES := [
	["gate", "concourse", ""],
	["concourse", "ticket_hall", ""],
	["ticket_hall", "signal_box", ""],
	["concourse", "platform", ""],
	["platform", "patrol_hall", ""],
	["patrol_hall", "conservatory", ""],
	["concourse", "flooded_track", ""],
	["flooded_track", "tunnel", "reed_bridge"],
	["tunnel", "conservatory", ""],
	["conservatory", "overpass", ""],
	["overpass", "concourse", "shortcut"],
]

const ENTRY := "gate"
const OBJECTIVE_REWARD := 3

var looted: Dictionary = {}  # room id -> salvage already taken
var cleared: Dictionary = {}  # room id -> true once its fight was won
var shortcut_open := false
var sluice_open := false


func room(room_id: String) -> Dictionary:
	return ROOMS[room_id]


func salvage_left(room_id: String) -> int:
	return int(ROOMS[room_id]["salvage"]) - int(looted.get(room_id, 0))


func encounter_of(room_id: String) -> String:
	if cleared.has(room_id):
		return ""
	return str(ROOMS[room_id].get("encounter", ""))


## Neighbouring rooms with the requirement to pass, as [{room, requires}].
func exits(room_id: String) -> Array:
	var out: Array = []
	for passage: Array in PASSAGES:
		if passage[0] == room_id:
			out.append({"room": passage[1], "requires": passage[2]})
		elif passage[1] == room_id:
			out.append({"room": passage[0], "requires": passage[2]})
	return out


func to_dict() -> Dictionary:
	return {"looted": looted.duplicate(), "cleared": cleared.duplicate(), "shortcut_open": shortcut_open, "sluice_open": sluice_open}


static func from_dict(data: Dictionary) -> District:
	var d := District.new()
	for key: String in data.get("looted", {}):
		d.looted[key] = int(data["looted"][key])
	for key: String in data.get("cleared", {}):
		d.cleared[key] = true
	d.shortcut_open = bool(data.get("shortcut_open", false))
	d.sluice_open = bool(data.get("sluice_open", false))
	return d
