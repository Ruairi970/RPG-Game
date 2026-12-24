class_name NamingLanguage
extends RefCounted
## A generated naming language (Martin O'Leary, "Generating naming languages"): a subset of the
## sounds in content, one syllable shape, one spelling style and banned letter pairs. One syllable
## is one morpheme. Morphemes tied to a meaning ("ash", "ford") are kept, so a people's place names
## share roots and sound alike; Dwarf Fortress shows such names with their meaning. Every random
## choice is from the history stream and leans toward the front of a shuffled list (r squared).

const PLACE_MIN := 5
const PLACE_MAX := 12
const TRIES := 60
const GIVEN_MIN := 4
const GIVEN_MAX := 9
## After an onset sibilant only these sounds may follow, so "st", "sk", "shn" but never "šž" or "fd".
const AFTER_SIBILANT := ["t", "k", "p", "n", "m", "l", "r", "w", "y"]

var consonants: PackedStringArray = []
var vowels: PackedStringArray = []
var sibilants: PackedStringArray = []
var liquids: PackedStringArray = []
var finals: PackedStringArray = []
var shape := ""
var spelling: Dictionary = {}
var banned: PackedStringArray = []
var morphemes: Dictionary = {}  # meaning -> spelled syllable
var generic: PackedStringArray = []  # syllables with no meaning, for given names
var _used: Dictionary = {}  # every syllable this language has made
var _rng: RandomNumberGenerator


static func make(def: HistoryDef, rng: RandomNumberGenerator) -> NamingLanguage:
	var l := NamingLanguage.new()
	l._rng = rng
	l.consonants = _subset(def.consonants, RngStreams.range_in(rng, 6, 12), rng)
	l.vowels = _subset(def.vowels, RngStreams.range_in(rng, 3, 6), rng)
	l.sibilants = _subset(def.sibilants, RngStreams.range_in(rng, 1, def.sibilants.size()), rng)
	l.liquids = _subset(def.liquids, RngStreams.range_in(rng, 1, def.liquids.size()), rng)
	l.finals = _subset(def.finals, RngStreams.range_in(rng, 2, 4), rng)
	l.shape = def.shapes[RngStreams.range_in(rng, 0, def.shapes.size() - 1)]
	l.spelling = def.spellings[RngStreams.range_in(rng, 0, def.spellings.size() - 1)]
	l.banned = def.banned
	return l


static func _subset(from: PackedStringArray, count: int, rng: RandomNumberGenerator) -> PackedStringArray:
	var pool := Array(from)
	for i in range(pool.size() - 1, 0, -1):
		var j := RngStreams.range_in(rng, 0, i)
		var t: Variant = pool[i]
		pool[i] = pool[j]
		pool[j] = t
	return PackedStringArray(pool.slice(0, mini(count, pool.size())))


func _pick(list: PackedStringArray) -> String:
	var r := RngStreams.unit(_rng)
	return list[mini(int(r * r * list.size()), list.size() - 1)]


## One spelled syllable in this language's shape, with no banned pair and no doubled letter.
func syllable() -> String:
	for attempt in TRIES:
		var sounds := ""
		var last := ""
		var i := 0
		while i < shape.length():
			var slot := shape[i]
			var optional := i + 1 < shape.length() and shape[i + 1] == "?"
			i += 2 if optional else 1
			# An optional onset sibilant comes a quarter of the time; other optional sounds half.
			if optional and RngStreams.unit(_rng) < (0.75 if slot == "S" else 0.5):
				continue
			var sound := ""
			match slot:
				"C":
					var allowed := consonants
					if last == "S":
						allowed = PackedStringArray(Array(consonants).filter(func(c: String) -> bool: return AFTER_SIBILANT.has(c)))
						if allowed.is_empty():
							continue
					sound = _pick(allowed)
				"V": sound = _pick(vowels)
				"S": sound = _pick(sibilants)
				"L": sound = _pick(liquids)
				"F": sound = _pick(finals)
			sounds += sound + "|"
			last = slot
		var spelled := ""
		for sound in sounds.split("|", false):
			spelled += str(spelling.get(sound, sound))
		if spelled != "" and ok(spelled) and not _used.has(spelled):
			_used[spelled] = true
			return spelled
	# A small language can run out of fresh syllables; reuse one rather than fail.
	return str(_used.keys()[RngStreams.range_in(_rng, 0, _used.size() - 1)]) if not _used.is_empty() else "a"


## Whether spelled letters avoid the banned pairs and doubled letters.
func ok(text: String) -> bool:
	for i in range(text.length() - 1):
		if text[i] == text[i + 1]:
			return false
	for pair in banned:
		if text.contains(pair):
			return false
	return true


## The morpheme for a meaning: made once, then always the same.
func morpheme(meaning: String) -> String:
	if not morphemes.has(meaning):
		morphemes[meaning] = syllable()
	return str(morphemes[meaning])


## A word built from the morphemes of `meanings`, in order, capitalised.
func word(meanings: PackedStringArray) -> String:
	var out := ""
	for m in meanings:
		out += morpheme(m)
	return capital(out)


## A given name: one or two syllables from the generic pool, reusing one now and then (O'Leary's
## pools: an existing syllable or one of 10 new ones).
func given_name() -> String:
	var out := ""
	for attempt in TRIES:
		out = ""
		var used := PackedStringArray()
		var count := 2 if RngStreams.unit(_rng) < 0.75 else 1
		for i in count:
			var pick := RngStreams.range_in(_rng, 0, generic.size() + 9)
			var s := ""
			if pick < generic.size():
				s = generic[pick]
			else:
				s = syllable()
				generic.append(s)
			if used.has(s):
				continue
			used.append(s)
			out += s
		if out.length() >= GIVEN_MIN and out.length() <= GIVEN_MAX and ok(out):
			break
	return capital(out)


static func capital(text: String) -> String:
	return text[0].to_upper() + text.substr(1) if text.length() > 0 else text
