class_name Mods
extends Part
## The mods put on an item (Caves of Qud's item mods), oldest first; at most 3, each once.
## `base_name` is the item's name before any mod, so the name can list them.

var list: PackedStringArray = []
var base_name := ""
