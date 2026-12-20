class_name Brain
extends Part
## What a creature wants and how it feels about others. Its intent is the next action,
## always shown, and it is exactly what happens (unless the target moved away).

var faction := ""
var temperament := "neutral"  # "aggressive", "neutral" or "docile"
var tags: PackedStringArray = []
var aim_parts: PackedStringArray = []
var fears: PackedStringArray = []  # factions it always runs from, even when it hates them
var feelings: Dictionary = {}  # Q3 saves only: entity id -> -100..100, overrides everything
## What this creature thinks of others, with reasons: [{"about", "value", "reason", "until"}].
## `until` is the tick it fades at, or -1 for never (Caves of Qud's timed opinions).
var opinions: Array = []
var intent: Dictionary = {}
var attacks_made := 0
var level := 1  # sets the experience a kill pays (Hero.kill_xp)
var sight := 0  # how far it notices others, in tiles; 0 means Zone.SIGHT_RADIUS


## Orders it is carrying out, newest on top: {"kind": "follow", "leader": id} or
## {"kind": "stay", "at": Vector2i}. The top one shapes its intent when nothing threatens it.
var goals: Array = []

const OPINION_DAYS := 7


func push_goal(goal: Dictionary) -> void:
	goals.append(goal)


func top_goal() -> Dictionary:
	return goals[goals.size() - 1] if not goals.is_empty() else {}


## Drops every goal of this kind ("" drops them all).
func clear_goals(kind := "") -> void:
	goals = goals.filter(func(g: Dictionary) -> bool: return kind != "" and str(g["kind"]) != kind)


## The id it follows, or "".
func leader() -> String:
	for i in range(goals.size() - 1, -1, -1):
		if str(goals[i]["kind"]) == "follow":
			return str(goals[i]["leader"])
	return ""


## Adds an opinion, or renews one with the same subject and reason.
func add_opinion(about: String, value: int, reason: String, until: int) -> void:
	for o: Dictionary in opinions:
		if str(o["about"]) == about and str(o["reason"]) == reason:
			o["value"] = value
			o["until"] = until
			return
	opinions.append({"about": about, "value": value, "reason": reason, "until": until})


## The opinions about someone that still hold at tick `now`.
func opinions_about(about: String, now: int) -> Array:
	var out: Array = []
	for o: Dictionary in opinions:
		if str(o["about"]) == about and (int(o["until"]) < 0 or now < int(o["until"])):
			out.append(o)
	return out


func opinion_of(about: String, now: int) -> int:
	var total := 0
	for o: Dictionary in opinions_about(about, now):
		total += int(o["value"])
	return total


func has_tag(tag: String) -> bool:
	return tags.has(tag)
