class_name DevTraces
extends RefCounted
## Scripted campaign inputs for screenshots and evidence runs. Not used by normal play.
## A step is an action dictionary (fight), or a string command:
##   depart, home, salvage, sluice, unchain, speaker, bandage, rest, defer, end, break,
##   go:<room>, build:<structure>:<plot>, move:<from>:<to>, choose:<evolution>

## Salvage the near rooms and come home: enough to build one structure.
const SCAVENGE: Array = [
	"depart", "go:concourse", "salvage", "go:ticket_hall", "salvage",
	"go:concourse", "go:gate", "home", "defer",
]
## Walk the bell orchard by luring the warden, then break away home.
const LURE_HOME: Array = [
	"depart", "go:concourse", "go:platform",
	{"type": "throw_noise", "slot": 5}, {"type": "brace"}, "end", "break",
	"go:gate", "home",
]
## Slip along the orchard line to slot 8 and come out the far side.
const SLIP_ORCHARD: Array = [
	{"type": "move", "slot": 2}, {"type": "move", "slot": 3, "depth": 1}, "end",
	{"type": "move", "slot": 4}, {"type": "move", "slot": 5}, "end",
	{"type": "move", "slot": 6, "depth": 1}, {"type": "move", "slot": 7},
]
const SLIP_PATROL: Array = [
	{"type": "move", "slot": 2}, {"type": "move", "slot": 3}, "end",
	{"type": "move", "slot": 4}, {"type": "move", "slot": 5}, "end",
	{"type": "move", "slot": 6, "depth": 1}, {"type": "move", "slot": 7},
]


static func by_name(trace_name: String) -> Array:
	match trace_name:
		"scavenge":
			return SCAVENGE
		"lure_home":
			return LURE_HOME
		"depot_loft":
			return SCAVENGE + ["build:signal_loft:0"]
		"map_loft":
			return SCAVENGE + ["build:signal_loft:0", "depart", "go:concourse", "go:ticket_hall", "go:signal_box", "speaker"]
		"map_garden":
			return SCAVENGE + ["build:rain_garden:0", "depart", "go:concourse", "go:flooded_track", "go:tunnel"]
		"patrol_fight":
			return ["depart", "go:concourse", "go:platform"] + SLIP_ORCHARD + ["go:patrol_hall", {"type": "move", "slot": 2}]
	return []


## Plays a trace. Returns the first step that failed as "step: reason", or "".
static func play(campaign: Campaign, trace: Array) -> String:
	for step: Variant in trace:
		var problem := ""
		if step is Dictionary:
			var result := campaign.act(step)
			problem = str(result.get("reason", "")) if not result.get("ok", false) else ""
		else:
			problem = _command(campaign, str(step))
		if problem != "":
			return "%s: %s" % [step, problem]
	return ""


static func _command(campaign: Campaign, command: String) -> String:
	var parts := command.split(":")
	match parts[0]:
		"depart": return campaign.depart()
		"home": return campaign.go_home()
		"salvage": return campaign.take_salvage()
		"sluice": return campaign.open_sluice()
		"unchain": return campaign.unchain_shortcut()
		"speaker": return campaign.trigger_speaker()
		"bandage": return campaign.bandage()
		"rest": return campaign.rest()
		"go": return campaign.go(parts[1])
		"build": return campaign.build(parts[1], int(parts[2]))
		"move": return campaign.move_structure(int(parts[1]), int(parts[2]))
		"defer":
			campaign.defer_offer()
		"end":
			campaign.end_turn()
		"break":
			campaign.break_away()
		"choose":
			return "" if campaign.choose(parts[1]) else "choice_refused"
		_:
			return "unknown_command"
	return ""
