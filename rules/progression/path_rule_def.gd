class_name PathRuleDef
extends Resource
## Turns one kind of deed the hero earned in the world into an entry on their path (Hero.journal),
## which class checks read (Q8.1). Content only: code never names a creature, person or place.

@export var id: String = ""
@export var deed: String = ""  # the DeedLog type it reads, such as "killed"
## Field -> accepted values; each value is a pattern for String.match ("power:*"). All must match.
@export var where: Dictionary = {}
@export var kind: String = ""  # the path kind it writes, such as "power_kill"
## Deed fields that make an entry unique: the same values never pay twice.
@export var key_fields: PackedStringArray = []
## Deed fields copied onto the path entry; "target" is always copied from `name_field`'s value.
@export var fields: PackedStringArray = []
@export var name_field: String = "target"  # the field whose thing is named in the text
@export var text: String = ""  # plain words; {name} is the named thing
