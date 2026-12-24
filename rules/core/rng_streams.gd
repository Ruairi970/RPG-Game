class_name RngStreams
extends RefCounted
## Named, independently seeded random streams. Presentation must never draw from
## the gameplay streams, so cosmetic randomness cannot change rewards.

const NAMES: PackedStringArray = ["encounter", "loot", "mutation", "offer", "cosmetic", "history"]

var master_seed: int
var _streams: Dictionary = {}


func _init(seed_value: int = 0) -> void:
	master_seed = seed_value
	for stream_name in NAMES:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%s" % [master_seed, stream_name])
		_streams[stream_name] = rng


func stream(stream_name: String) -> RandomNumberGenerator:
	assert(_streams.has(stream_name), "Unknown RNG stream: %s" % stream_name)
	return _streams[stream_name]


func to_dict() -> Dictionary:
	var states := {}
	for stream_name: String in _streams:
		var rng: RandomNumberGenerator = _streams[stream_name]
		states[stream_name] = {"seed": str(rng.seed), "state": str(rng.state)}
	return {"master_seed": master_seed, "streams": states}


static func from_dict(data: Dictionary) -> RngStreams:
	var streams := RngStreams.new(int(data.get("master_seed", 0)))
	var states: Dictionary = data.get("streams", {})
	for stream_name: String in states:
		if not streams._streams.has(stream_name):
			continue
		var rng: RandomNumberGenerator = streams._streams[stream_name]
		rng.seed = int(states[stream_name]["seed"])
		rng.state = int(states[stream_name]["state"])
	return streams


## Draws for code that has been handed one stream (the history generator): every random number in
## rules/ goes through this file, so the architecture test can hold that line.
static func range_in(rng: RandomNumberGenerator, from: int, to: int) -> int:
	return rng.randi_range(from, to)


static func unit(rng: RandomNumberGenerator) -> float:
	return rng.randf()
