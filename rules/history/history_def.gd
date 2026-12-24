class_name HistoryDef
extends Resource
## What generated histories are built from (content/history/history.tres): sounds and spelling for
## naming languages (Martin O'Leary's method), the meanings morphemes can carry, the kinds of sites,
## terrain, roles, artifacts and temperaments the simulation uses. It holds no names: every name
## of a person, people or place is made from these sounds each game.

## Naming languages. Consonants and vowels are sound symbols; `spellings` lists styles, each a
## Dictionary sound -> letters, applied together ("S" -> "sh" in one style, "sch" in another).
@export var consonants: PackedStringArray = []
@export var vowels: PackedStringArray = []
@export var sibilants: PackedStringArray = []
@export var liquids: PackedStringArray = []
@export var finals: PackedStringArray = []
## Syllable shapes: C consonant, V vowel, S sibilant, L liquid, F final; "?" after one makes it optional.
@export var shapes: PackedStringArray = []
@export var spellings: Array[Dictionary] = []
@export var banned: PackedStringArray = []  # spelled letter pairs no word may hold
## Meaning pools: pool id -> glosses. Sites are named "adjective + site kind gloss", people from
## "virtue" and "nature", artifacts from "adjective + artifact kind gloss".
@export var meanings: Dictionary = {}
## Site kinds: id -> {"gloss": String, "terrains": [terrain ids], "pop": int}
@export var site_kinds: Dictionary = {}
@export var terrains: PackedStringArray = []
## How each terrain reads in a sentence: terrain -> {"the": "the hills", "in": "in the hills"}
@export var terrain_words: Dictionary = {}
## Roles notable figures take, with the temperaments that favour them: role -> {"gloss", "weight"}
@export var roles: Dictionary = {}
## Artifact kinds: id -> {"gloss": String, "blueprint": String, "materials": {terrain: [material]}, "mods": [mod ids]}
@export var artifacts: Dictionary = {}
## Temperaments: id -> {"gloss": String, "weights": {action: float}, "roles": {role: float}}
@export var temperaments: Dictionary = {}
## Cognomens a figure can earn: deed -> [English epithets]
@export var epithets: Dictionary = {}
