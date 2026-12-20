class_name BlueprintDef
extends Resource
## A template for entities, like a Qud object blueprint. Parts listed here override
## the parent's params key by key.

@export var id := ""
@export var inherits := ""
@export var abstract := false
@export var display_name := ""
@export var parts: Array[Dictionary] = []  # each {"type": String, "params": Dictionary}
@export var tags: PackedStringArray = []
