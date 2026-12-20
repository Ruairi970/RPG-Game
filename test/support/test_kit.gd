class_name TestKit
extends RefCounted
## Q6 replaced the shared Q5 kit (rocks, a noisemaker, a sling) with archetype kits. Tests that
## need one of those things hand it to the hero here instead.


## Gives the hero a new item of each blueprint; returns their ids in order.
static func hand(z: Zone, blueprints: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for bp_id: String in blueprints:
		var item := z.db.blueprints.spawn(bp_id, "test_%s_%d" % [bp_id, z.entities.size()])
		z.give(z.hero(), item)
		out.append(item.id)
	return out


## The Q5 kit: two rocks, a noisemaker, a sling and two sling stones.
static func q5_kit(z: Zone) -> PackedStringArray:
	return hand(z, ["rock", "rock", "noisemaker", "sling", "sling_stone", "sling_stone"])
