class_name DevTraces
extends RefCounted
## Scripted campaign inputs for screenshots and evidence runs. Not used by normal play.
## A step is a fight action dictionary, or a string command:
##   depart, home, salvage, sluice, unchain, speaker, bandage, rest, defer, select,
##   end (pass), break, torch, tonic, go:<room>, buy:<item>, search[:<item>],
##   drop:<slot>, build:<structure>:<plot>, move:<from>:<to>, choose:<evolution>

## Loot the near rooms and come home.
const SCAVENGE: Array = [
	"depart", "go:concourse", "salvage", "search", "go:ticket_hall", "salvage",
	"go:concourse", "go:gate", "home",
]
## Win the bell orchard: lure the warden onto the bell, strike between lures.
const WIN_ORCHARD: Array = [
	{"type": "throw_noise", "slot": 4}, {"type": "strike", "slot": 5},
	{"type": "throw_noise", "slot": 4}, {"type": "strike", "slot": 5},
	{"type": "strike", "slot": 5},
]
## Win the maintenance hall: strike the front hound until both are down.
const WIN_PATROL: Array = [
	{"type": "strike", "slot": 4}, {"type": "strike", "slot": 4},
	{"type": "strike", "slot": 4}, {"type": "strike", "slot": 4},
]
const TO_ORCHARD: Array = ["buy:noisemaker", "buy:noisemaker", "depart", "go:concourse", "go:platform"]


static func by_name(trace_name: String) -> Array:
	match trace_name:
		"scavenge":
			return SCAVENGE
		"depot_loft":
			return SCAVENGE + ["build:signal_loft:0", "buy:torch", "buy:bandage", "buy:noisemaker", "buy:noisemaker"]
		"map_loft":
			return SCAVENGE + ["build:signal_loft:0", "buy:crowbar", "depart", "go:concourse", "go:ticket_hall",
				"search:crowbar", "go:signal_box", "speaker"]
		"map_garden":
			return ["build:rain_garden:0", "depart", "go:concourse", "go:flooded_track", "go:tunnel"]
		"creator":
			return []
		"lineman_orchard":
			return ["create:electrician:reed_bodied:coppervein", "buy:noisemaker", "depart", "go:concourse", "go:platform", {"type": "pulse", "slot": 4}]
		"orchard_fight":
			return TO_ORCHARD + [{"type": "throw_noise", "slot": 4}]
		"patrol_fight":
			return TO_ORCHARD + WIN_ORCHARD + ["go:patrol_hall", {"type": "strike", "slot": 4}]
		"selection":
			return TO_ORCHARD + WIN_ORCHARD + ["go:patrol_hall"] + WIN_PATROL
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
		"torch": return campaign.light_torch()
		"tonic": return campaign.drink_tonic()
		"select": return campaign.open_selection()
		"go": return campaign.go(parts[1])
		"buy": return campaign.buy(parts[1])
		"search": return campaign.search(parts[1] if parts.size() > 1 else "")
		"drop": return campaign.drop(int(parts[1]))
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
		"create":
			return campaign.create_hero(campaign.hero.display_name, parts[1], parts[2], PackedStringArray(), parts[3])
		_:
			return "unknown_command"
	return ""
