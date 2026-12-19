class_name DevTraces
extends RefCounted
## Scripted inputs for screenshots and evidence runs. Not used by normal play.

const LURE: Array = [
	{"type": "throw_noise", "slot": 5}, {"type": "brace"}, "end", "retreat",
]
const PROTECT: Array = [
	{"type": "move", "slot": 2}, {"type": "guard", "slot": 3}, "end", "retreat",
]
const BOTH: Array = [
	{"type": "throw_noise", "slot": 5}, {"type": "brace"}, "end",
	{"type": "move", "slot": 2}, {"type": "guard", "slot": 3}, "end", "retreat",
]
const TRIAL_RIBS: Array = [
	{"type": "move", "slot": 2}, {"type": "guard", "slot": 3}, "end", "retreat",
	"choose:lantern_ribs",
	{"type": "move", "slot": 2}, {"type": "shelter_swarm", "slot": 3},
]
const TRIAL_HUSH: Array = [
	{"type": "throw_noise", "slot": 5}, {"type": "brace"}, "end",
	{"type": "move", "slot": 2}, {"type": "guard", "slot": 3}, "end", "retreat",
	"choose:hush_orchard",
	{"type": "move", "slot": 2}, {"type": "plant_silence"}, "end",
]
