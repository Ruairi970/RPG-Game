class_name QuestDef
extends Resource
## A quest: named steps that can be done in any order or skipped, and experience paid once
## when it is finished by any route (Caves of Qud's FinishQuest rule).

@export var id := ""
@export var name := ""
@export var steps: PackedStringArray = []
@export var step_text: Dictionary = {}  # step id -> what the journal says about it
@export var xp := 0
