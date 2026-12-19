class_name Traces
extends RefCounted
## Scripted action traces for the bell orchard. Each entry is an action
## dictionary, or "end" to end the turn.

const LURE: Array = [
	{"type": "throw_noise", "slot": 5}, {"type": "brace"}, "end",
	{"type": "brace"}, "end",
]
const PROTECT: Array = [
	{"type": "move", "slot": 2}, {"type": "guard", "slot": 3}, "end",
]
const BOTH: Array = [
	{"type": "throw_noise", "slot": 5}, {"type": "brace"}, "end",
	{"type": "move", "slot": 2}, {"type": "guard", "slot": 3}, "end",
]
const NEITHER: Array = [
	{"type": "brace"}, "end",
	{"type": "brace"}, "end",
]
## Repeats the same lure twice in one fight. Must not count twice.
const LURE_TWICE: Array = [
	{"type": "throw_noise", "slot": 5}, {"type": "brace"}, "end",
	{"type": "throw_noise", "slot": 5}, {"type": "brace"}, "end",
]


static func run(trace: Array, encounter_id: String = "enc1", seed_value: int = 42, practice: bool = false) -> Encounter:
	var enc := Scenarios.bell_orchard(encounter_id, seed_value, practice)
	for step: Variant in trace:
		if step is String and step == "end":
			enc.end_turn()
		else:
			var result := enc.act(step)
			assert(result["ok"], "trace step failed: %s (%s)" % [step, result["reason"]])
	return enc


## Runs the traces as separate encounters for one hero and opens an offer.
static func hero_after(traces: Array, seed_value: int = 42) -> Hero:
	var hero := Hero.new("hero", "Test Survivor")
	for i in traces.size():
		var enc := run(traces[i], "enc%d" % (i + 1), seed_value)
		hero.evidence.absorb(enc.deeds, enc.practice, enc.resonance)
	return hero


static func offered_ids(offer: Dictionary) -> PackedStringArray:
	var ids := PackedStringArray()
	for choice: Dictionary in offer["choices"]:
		ids.append(choice["evolution_id"])
	return ids
