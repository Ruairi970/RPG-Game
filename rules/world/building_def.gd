class_name BuildingDef
extends Resource
## A kind of building for the hub (Loop Hero's camp on a city-builder map). Each kind unlocks a new
## thing, never a bigger number. Rules read these properties, never the kind's id.

@export var id: String = ""
@export var display_name: String = ""
@export var blueprint: String = ""  # the core piece: it carries the Building part (who lives and works here)
@export var cost: Dictionary = {}  # material blueprint id -> count
@export var build_turns: int = 10  # how long building it takes, in turns
## Its shape, turned 0: rows of "#" timber wall, "+" doorway, "." floor, `core` (where the core piece
## stands) and letters in `pieces` (furniture: piece character -> blueprint).
@export var footprint: PackedStringArray = []
@export var core: String = ""
@export var pieces: Dictionary = {}
@export var unlocks: String = ""  # what it opens up, in words, shown before you pay
## Where it may stand: "anywhere", "in_glow" (within the heart's glow) or "not_in_glow".
@export var placement: String = "anywhere"
@export var beds: int = 0  # people who can sleep in it
@export var holds: bool = false  # a stockpile: building costs and workers draw on it
@export var heals: String = ""  # "double": anyone within heal_reach of it regenerates twice as fast
@export var heal_reach: int = 0  # steps from its nearest tile
## The work a resident does there each dawn: {"makes": blueprint, "count": n, "uses": {blueprint:
## count}} or {"tends": true} (crippled parts within heal_reach mend, with a scar). Empty: no work.
@export var job: Dictionary = {}
