class_name Brain
extends Part
## What a creature wants and how it feels about others. Its intent is the next action,
## always shown, and it is exactly what happens (unless the target moved away).

var faction := ""
var temperament := "neutral"  # "aggressive", "neutral" or "docile"
var tags: PackedStringArray = []
var aim_parts: PackedStringArray = []
var fears: PackedStringArray = []  # factions it always runs from, even when it hates them
var feelings: Dictionary = {}  # entity id -> -100..100, overrides the faction relation
var intent: Dictionary = {}
var attacks_made := 0
var level := 1  # sets the experience a kill pays (Hero.kill_xp)


func has_tag(tag: String) -> bool:
	return tags.has(tag)
