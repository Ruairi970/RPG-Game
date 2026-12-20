class_name Armor
extends Part
## Armour value per body part; "*" is the default for parts not listed.

var av: Dictionary = {}


func av_for(part_id: String) -> int:
	return int(av.get(part_id, av.get("*", 0)))
