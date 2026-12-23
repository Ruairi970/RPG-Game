class_name BuildingDef
extends Resource
## A kind of building for the hub (Loop Hero's camp on a city-builder map). Each kind unlocks a new
## thing, never a bigger number. Rules read these properties, never the kind's id.

@export var id: String = ""
@export var display_name: String = ""
@export var blueprint: String = ""  # the entity it puts on the tile
@export var cost: Dictionary = {}  # material blueprint id -> count
@export var build_turns: int = 10  # how long building it takes, in turns
@export var unlocks: String = ""  # what it opens up, in words, shown before you pay
## Where it may stand: "anywhere", "in_glow" (within the heart's glow) or "not_in_glow".
@export var placement: String = "anywhere"
@export var beds: int = 0  # people who can sleep in it
@export var holds: bool = false  # a stockpile: building costs and workers draw on it
@export var station: String = ""  # recipes made beside it name this (see RecipeDef.station)
@export var heals: String = ""  # "full": sleeping near it heals every part and closes bleeding
@export var heal_reach: int = 0  # how near a shelter must be for its healing to reach a sleeper
## The work a resident does there each dawn: {"makes": blueprint, "uses": {blueprint: count}} or
## {"tends": true} (crippled parts heal in the next sleep). Empty: nobody works it.
@export var job: Dictionary = {}
