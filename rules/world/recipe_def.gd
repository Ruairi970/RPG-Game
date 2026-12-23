class_name RecipeDef
extends Resource
## Something the hero can make (Caves of Qud's tinkering recipes): an item from materials, or a
## mod put on an item. Known from the archetype's kit or taught in the salt rite.

@export var id: String = ""
@export var display_name: String = ""
@export var kind: String = "item"  # "item" or "mod"
@export var makes: String = ""  # item recipes: the blueprint made
@export var needs: Dictionary = {}  # blueprint id -> count, used up
## Mods: what it fits ("armour", or weapon classes such as "blade") and what it adds ("pv", "av").
@export var fits: PackedStringArray = []
@export var effect: Dictionary = {}
@export var anyone_with: String = ""  # a carried tool that lets anyone use it (a whetstone), or ""
@export var makes_count: int = 1  # how many it makes at once (arrows come six to a batch)
## A building that unlocks it (Loop Hero): anyone beside a building whose kind has this station can
## use it, and item recipes with a station can only be made there. "" for none.
@export var station: String = ""
## When set, that station must itself stand beside a building with this station (a pick needs a
## forge beside a workbench), so the layout decides whether you can make it.
@export var station_beside: String = ""
