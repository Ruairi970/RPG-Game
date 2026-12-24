class_name HistorySim
extends RefCounted
## Simulated legends, the way Dwarf Fortress writes its world history before play: peoples found
## sites, grow, trade, quarrel, raid, fight, make peace, marry, raise shrines and make artifacts;
## notable figures are born, lead, inherit, usurp and die. Each step a people does what its state
## allows, weighted by its temperament (content), and every event records the event that caused
## it, so a war names the dispute behind it. Only the history stream is drawn. The texts come after
## (HistoryWriter). No name is written anywhere: each people's naming language makes them.

const PEOPLES := 3
const SITES := 12
const EXTRA_LINKS := 4
const STEP := 10
const YEARS := 400
const LEADER_AGE := 18  # a figure enters history grown
const NOTABLE := 4  # events at or above this weight are carved and told
const WEIGHTS := {"integration": 10, "conquest": 8, "usurpation": 7, "craft": 6, "loss": 6, "first_founding": 6, "battle": 5, "shrine": 5, "marriage": 4, "peace": 4, "founding": 4, "raid": 4, "succession": 3, "dispute": 3, "abandonment": 3, "gift": 4, "trade": 2, "hard_years": 1, "death": 2, "leader_death": 4, "taken": 5}
const TYPES: PackedStringArray = ["founding", "death", "succession", "usurpation", "hard_years", "abandonment", "trade", "dispute", "raid", "battle", "conquest", "peace", "marriage", "shrine", "craft", "gift", "loss", "taken", "integration"]

var def: HistoryDef
var rng: RandomNumberGenerator
var h := History.new()
var langs: Dictionary = {}  # people id -> NamingLanguage
var leaders: Dictionary = {}  # people id -> figure id
var relation: Dictionary = {}  # "p0|p1" -> int
var grudge: Dictionary = {}  # "p0|p1" -> the event id that last soured it
var last_war: Dictionary = {}  # "p0|p1" -> {year, event}
var last_peace: Dictionary = {}  # "p0|p1" -> event id
var _ids := 0
var _names: Dictionary = {}  # every name used, so none repeats


static func run(history_def: HistoryDef, stream: RandomNumberGenerator) -> History:
	var sim := HistorySim.new()
	sim.def = history_def
	sim.rng = stream
	sim._make_sites()
	sim._make_peoples()
	for year in range(0, YEARS, STEP):
		sim._step(year)
	sim._ensure_artifact(int(sim.h.events[-1]["year"]))
	sim._integration(YEARS)
	return sim.h


# --- the land ---

func _make_sites() -> void:
	for i in SITES:
		var terrain := def.terrains[RngStreams.range_in(rng, 0, def.terrains.size() - 1)]
		var kinds := PackedStringArray()
		var all_kinds := PackedStringArray(def.site_kinds.keys())
		all_kinds.sort()
		for k in all_kinds:
			if (def.site_kinds[k]["terrains"] as Array).has(terrain):
				kinds.append(k)
		var kind := kinds[RngStreams.range_in(rng, 0, kinds.size() - 1)]
		h.sites["s%d" % i] = {"name": "", "meaning": "", "kind": kind, "terrain": terrain, "people": "", "pop": 0, "shrine": false, "ruin": false, "founded": -1, "next": []}
	for i in range(1, SITES):
		_link("s%d" % i, "s%d" % RngStreams.range_in(rng, 0, i - 1))
	for i in EXTRA_LINKS:
		var a := RngStreams.range_in(rng, 0, SITES - 1)
		var b := RngStreams.range_in(rng, 0, SITES - 1)
		if a != b:
			_link("s%d" % a, "s%d" % b)


func _link(a: String, b: String) -> void:
	if not (h.sites[a]["next"] as Array).has(b):
		(h.sites[a]["next"] as Array).append(b)
		(h.sites[b]["next"] as Array).append(a)


func _make_peoples() -> void:
	var temps := PackedStringArray(def.temperaments.keys())
	temps.sort()
	for i in PEOPLES:
		var pid := "p%d" % i
		var lang := NamingLanguage.make(def, rng)
		langs[pid] = lang
		var nature := _gloss("nature")
		var folk := _gloss("folk")
		var t := temps[RngStreams.range_in(rng, 0, temps.size() - 1)]
		h.peoples[pid] = {"name": _unique(func() -> String: return lang.word(PackedStringArray([nature, folk]))), "meaning": "the %s %s" % [nature, folk], "temperament": t, "terrain": def.terrains[RngStreams.range_in(rng, 0, def.terrains.size() - 1)]}
	var years: Array = []
	for i in PEOPLES:
		years.append(RngStreams.range_in(rng, 0, STEP - 1))
	years.sort()
	for pid in h.people_ids():
		var site := _free_site(pid, "")
		var year := int(years.pop_front())
		var founder := _new_figure(pid, year, "leader", "")
		leaders[pid] = founder
		_found(pid, site, founder, year, "", true)
		for other in h.people_ids():
			if other != pid:
				relation[_pair(pid, other)] = 0


func _gloss(pool: String) -> String:
	var list: Array = def.meanings[pool]
	return str(list[RngStreams.range_in(rng, 0, list.size() - 1)])


func _unique(make: Callable) -> String:
	var name := ""
	for attempt in 40:
		name = make.call()
		if not _names.has(name):
			break
	_names[name] = true
	return name


## A free site for `pid`: next to `near` if given, else anywhere, preferring its home terrain.
func _free_site(pid: String, near: String) -> String:
	var pool := PackedStringArray()
	if near != "":
		for n: String in h.sites[near]["next"]:
			if str(h.sites[n]["people"]) == "" and not bool(h.sites[n]["ruin"]):
				pool.append(n)
	else:
		for sid: String in h.sites:
			if str(h.sites[sid]["people"]) == "":
				pool.append(sid)
	if pool.is_empty():
		return ""
	pool.sort()
	var home := str(h.peoples[pid]["terrain"])
	var best := PackedStringArray()
	for sid in pool:
		if str(h.sites[sid]["terrain"]) == home:
			best.append(sid)
	var from := best if not best.is_empty() else pool
	return from[RngStreams.range_in(rng, 0, from.size() - 1)]


func _found(pid: String, sid: String, founder: String, year: int, cause: String, first: bool) -> String:
	var site: Dictionary = h.sites[sid]
	var lang: NamingLanguage = langs[pid]
	var kind_gloss := str(def.site_kinds[site["kind"]]["gloss"])
	var adj := ""
	var name := ""
	for attempt in 40:
		adj = _gloss("adjective")
		name = lang.word(PackedStringArray([adj, kind_gloss]))
		if name.length() < NamingLanguage.PLACE_MIN:
			name = lang.word(PackedStringArray([adj, _gloss("nature"), kind_gloss]))
		if name.length() <= NamingLanguage.PLACE_MAX and name.length() >= NamingLanguage.PLACE_MIN and not _names.has(name):
			break
	_names[name] = true
	site["name"] = name
	site["meaning"] = "the %s %s" % [adj, kind_gloss]
	site["people"] = pid
	site["pop"] = int(def.site_kinds[site["kind"]]["pop"])
	site["founded"] = year
	site["ruin"] = false
	var e := _event(year, "founding", [pid], [sid], [founder], "", cause, "first" if first else "")
	if first:
		e["weight"] = WEIGHTS["first_founding"]
	_earn(founder, "found")
	return str(e["id"])


# --- figures ---

func _new_figure(pid: String, year: int, role: String, parent: String) -> String:
	var fid := "f%d" % h.figures.size()
	var lang: NamingLanguage = langs[pid]
	h.figures[fid] = {"name": _unique(func() -> String: return lang.given_name()), "epithet": "", "people": pid, "role": role, "born": year - LEADER_AGE, "died": -1, "parent": parent, "spouse": "", "lifespan": RngStreams.range_in(rng, 50, 80)}
	return fid


func _alive(fid: String, year: int) -> bool:
	return fid != "" and h.figures.has(fid) and int(h.figures[fid]["died"]) < 0 and int(h.figures[fid]["born"]) <= year


func _living(pid: String, year: int, role := "") -> PackedStringArray:
	var out := PackedStringArray()
	for fid: String in h.figures:
		var f: Dictionary = h.figures[fid]
		if str(f["people"]) == pid and _alive(fid, year) and (role == "" or str(f["role"]) == role):
			out.append(fid)
	out.sort()
	return out


func _earn(fid: String, deed: String) -> void:
	if fid == "" or str(h.figures[fid]["epithet"]) != "" or not def.epithets.has(deed):
		return
	var list: Array = def.epithets[deed]
	h.figures[fid]["epithet"] = str(list[RngStreams.range_in(rng, 0, list.size() - 1)])


func _die(fid: String, year: int, cause: String, how: String) -> String:
	h.figures[fid]["died"] = year
	var pid := str(h.figures[fid]["people"])
	var e := _event(year, "death", [pid], [], [fid], "", cause, how)
	if leaders.get(pid, "") == fid:
		e["weight"] = WEIGHTS["leader_death"]
	for aid: String in h.artifacts:
		var a: Dictionary = h.artifacts[aid]
		if str(a["holder"]) == fid and not bool(a["lost"]):
			_pass_on(aid, fid, year, str(e["id"]), how)
	if leaders.get(pid, "") == fid:
		_succeed(pid, year, str(e["id"]))
	return str(e["id"])


## A dead holder's artifact: lost where they fell in a fight, else it goes to their people's leader.
func _pass_on(aid: String, fid: String, year: int, cause: String, how: String) -> void:
	var a: Dictionary = h.artifacts[aid]
	var pid := str(h.figures[fid]["people"])
	if how == "fell":
		a["lost"] = true
		a["holder"] = ""
		_event(year, "loss", [pid], [str(a["site"])], [fid], aid, cause, "fell")
		return
	var heir := str(leaders.get(pid, ""))
	if heir == fid or not _alive(heir, year):
		var kin := _living(pid, year)
		heir = kin[0] if not kin.is_empty() else ""
	a["holder"] = heir
	if heir == "":
		a["lost"] = true
		_event(year, "loss", [pid], [str(a["site"])], [fid], aid, cause, "buried")


func _succeed(pid: String, year: int, cause: String) -> void:
	var old := str(leaders[pid])
	var heirs := PackedStringArray()
	for fid in _living(pid, year):
		if str(h.figures[fid]["parent"]) == old:
			heirs.append(fid)
	var champions := _living(pid, year, "champion")
	var usurp := float(def.temperaments[h.peoples[pid]["temperament"]].get("usurp", 0.0))
	# A champion pushes the heirs aside now and then (as often as the temperament says); with no
	# heir the people simply choose someone.
	if not champions.is_empty() and not heirs.is_empty() and RngStreams.unit(rng) < usurp:
		var usurper := champions[RngStreams.range_in(rng, 0, champions.size() - 1)]
		leaders[pid] = usurper
		h.figures[usurper]["role"] = "leader"
		_event(year, "usurpation", [pid], _seat_list(pid), [usurper, old], "", cause, "")
		_earn(usurper, "usurp")
		return
	var heir := heirs[0] if not heirs.is_empty() else ""
	if heir == "":
		var anyone := _living(pid, year)
		heir = anyone[0] if not anyone.is_empty() else _new_figure(pid, year, "leader", old)
	leaders[pid] = heir
	h.figures[heir]["role"] = "leader"
	_event(year, "succession", [pid], _seat_list(pid), [heir, old], "", cause, "heir" if str(h.figures[heir]["parent"]) == old else "chosen")


## The people's largest site, where its leader sits; "" if it holds none.
func _seat(pid: String) -> String:
	var best := ""
	for sid in _sites_of(pid):
		if best == "" or int(h.sites[sid]["pop"]) > int(h.sites[best]["pop"]):
			best = sid
	return best


func _seat_list(pid: String) -> Array:
	var seat := _seat(pid)
	return [seat] if seat != "" else []


func _sites_of(pid: String) -> PackedStringArray:
	var out := PackedStringArray()
	for sid: String in h.sites:
		if str(h.sites[sid]["people"]) == pid and not bool(h.sites[sid]["ruin"]):
			out.append(sid)
	out.sort()
	return out


# --- a step ---

func _step(year: int) -> void:
	var order := h.people_ids()
	var shift := (year / STEP) % order.size()
	for i in order.size():
		var pid := order[(i + shift) % order.size()]
		if _sites_of(pid).is_empty():
			continue
		# Each people's turn of the decade falls on one year, never before the last event, so
		# events stay in order and no one acts after the year they die.
		var last := int(h.events[-1]["year"]) if not h.events.is_empty() else 0
		var y := clampi(year + RngStreams.range_in(rng, 0, STEP - 1), last, year + STEP - 1)
		y = maxi(y, last)
		_age(pid, y)
		_grow(pid, y)
		_act(pid, y)


func _age(pid: String, year: int) -> void:
	for fid in _living(pid, year):
		var f: Dictionary = h.figures[fid]
		if year - int(f["born"]) >= int(f["lifespan"]):
			_die(fid, year, "", "old")
	if RngStreams.unit(rng) < 0.6:
		var roles: Dictionary = def.temperaments[h.peoples[pid]["temperament"]]["roles"]
		var role := _weighted(roles)
		var kin := _living(pid, year)
		var parent := kin[RngStreams.range_in(rng, 0, kin.size() - 1)] if not kin.is_empty() and RngStreams.unit(rng) < 0.6 else ""
		_new_figure(pid, year, role, parent)


func _grow(pid: String, year: int) -> void:
	for sid in _sites_of(pid):
		var site: Dictionary = h.sites[sid]
		site["pop"] = mini(int(site["pop"]) + RngStreams.range_in(rng, 0, 2), int(def.site_kinds[site["kind"]]["pop"]) * 3)
	if RngStreams.unit(rng) < 0.1:
		var sites := _sites_of(pid)
		var sid := sites[RngStreams.range_in(rng, 0, sites.size() - 1)]
		var e := _event(year, "hard_years", [pid], [sid], [], "", "", _gloss("hardship"))
		h.sites[sid]["pop"] = int(h.sites[sid]["pop"]) - RngStreams.range_in(rng, 2, 5)
		if int(h.sites[sid]["pop"]) <= 0 and _sites_of(pid).size() > 1:
			_abandon(sid, year, str(e["id"]))


func _abandon(sid: String, year: int, cause: String) -> void:
	var pid := str(h.sites[sid]["people"])
	h.sites[sid]["ruin"] = true
	h.sites[sid]["pop"] = 0
	_event(year, "abandonment", [pid], [sid], [], "", cause, "")
	h.sites[sid]["people"] = ""


func _act(pid: String, year: int) -> void:
	var weights: Dictionary = def.temperaments[h.peoples[pid]["temperament"]]["weights"]
	var options := {}
	var leader := str(leaders[pid])
	var near := _neighbours(pid)
	var pop := 0
	for sid in _sites_of(pid):
		pop += int(h.sites[sid]["pop"])
	if pop >= 5 * _sites_of(pid).size() and _expansion(pid) != "":
		options["found"] = float(weights.get("found", 0.0))
	for other: String in near:
		var key := _pair(pid, other)
		var rel := int(relation[key])
		if rel > -30:
			options["trade:" + other] = float(weights.get("trade", 0.0))
		if rel < 40:
			options["dispute:" + other] = float(weights.get("dispute", 0.0))
		if rel < -20 and grudge.has(key) and not _living(pid, year, "champion").is_empty():
			options["raid:" + other] = float(weights.get("raid", 0.0))
		if rel < -50 and grudge.has(key):
			options["war:" + other] = float(weights.get("war", 0.0)) * 1.5
		if last_war.has(key) and year - int(last_war[key]["year"]) <= 40 and rel < -30:
			options["peace:" + other] = float(weights.get("peace", 0.0)) * 2.0
		if rel > 15 and _alive(leader, year) and not _unwed(other, year).is_empty() and not _unwed(pid, year).is_empty():
			options["marriage:" + other] = float(weights.get("marriage", 0.0))
		if rel > 20 and not _held_by(pid, year).is_empty():
			options["gift:" + other] = float(weights.get("gift", weights.get("trade", 0.0))) * 0.5
	if not _living(pid, year, "priest").is_empty() and _unshrined(pid) != "":
		options["shrine"] = float(weights.get("shrine", 0.0))
	if not _living(pid, year, "smith").is_empty():
		options["craft"] = float(weights.get("craft", 0.0))
	options["rest"] = 1.0
	var pick := _weighted(options)
	var parts := pick.split(":")
	var other := parts[1] if parts.size() > 1 else ""
	match parts[0]:
		"found": _found(pid, _expansion(pid), leader if _alive(leader, year) else (_envoy(pid, year) if _envoy(pid, year) != "" else _new_figure(pid, year, "leader", "")), year, _latest(pid, ["founding", "hard_years"]), false)
		"trade": _trade(pid, other, year)
		"dispute": _dispute(pid, other, year)
		"raid": _raid(pid, other, year)
		"war": _war(pid, other, year)
		"peace": _peace(pid, other, year)
		"marriage": _marriage(pid, other, year)
		"gift": _gift(pid, other, year)
		"shrine": _shrine(pid, year)
		"craft": _craft(pid, year, "")


func _weighted(options: Dictionary) -> String:
	var keys := PackedStringArray(options.keys())
	keys.sort()
	var total := 0.0
	for k in keys:
		total += float(options[k])
	var r := RngStreams.unit(rng) * total
	for k in keys:
		r -= float(options[k])
		if r <= 0.0 and float(options[k]) > 0.0:
			return k
	return keys[keys.size() - 1]


func _pair(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


func _neighbours(pid: String) -> PackedStringArray:
	var out := PackedStringArray()
	for sid in _sites_of(pid):
		for n: String in h.sites[sid]["next"]:
			var other := str(h.sites[n]["people"])
			if other != "" and other != pid and not out.has(other):
				out.append(other)
	out.sort()
	return out


func _expansion(pid: String) -> String:
	for sid in _sites_of(pid):
		for n: String in h.sites[sid]["next"]:
			if str(h.sites[n]["people"]) == "" and not bool(h.sites[n]["ruin"]):
				return _free_site(pid, sid)
	return ""


## The nearest pair of sites between two peoples: [ours, theirs].
func _border(pid: String, other: String) -> PackedStringArray:
	for sid in _sites_of(pid):
		for n: String in h.sites[sid]["next"]:
			if str(h.sites[n]["people"]) == other:
				return PackedStringArray([sid, n])
	return PackedStringArray()


func _latest(pid: String, types: Array, other := "") -> String:
	for i in range(h.events.size() - 1, -1, -1):
		var e: Dictionary = h.events[i]
		if types.has(str(e["type"])) and (e["peoples"] as Array).has(pid) and (other == "" or (e["peoples"] as Array).has(other)):
			return str(e["id"])
	return ""


## Who speaks for a people: an envoy, else its leader, else anyone living, else "".
func _envoy(pid: String, year: int) -> String:
	var envoys := _living(pid, year, "envoy")
	if not envoys.is_empty():
		return envoys[0]
	var leader := str(leaders[pid])
	if _alive(leader, year):
		return leader
	var anyone := _living(pid, year)
	return anyone[0] if not anyone.is_empty() else ""


func _trade(pid: String, other: String, year: int) -> void:
	var b := _border(pid, other)
	var key := _pair(pid, other)
	relation[key] = mini(int(relation[key]) + 15, 100)
	var figs: Array = []
	var envoy := _envoy(pid, year)
	if envoy != "":
		figs.append(envoy)
	_event(year, "trade", [pid, other], [b[0], b[1]], figs, "", _latest(pid, ["trade", "peace", "marriage"], other), "")


func _dispute(pid: String, other: String, year: int) -> void:
	var b := _border(pid, other)
	var key := _pair(pid, other)
	relation[key] = maxi(int(relation[key]) - 30, -100)
	var e := _event(year, "dispute", [pid, other], [b[1]], [], "", _latest(pid, ["raid", "battle", "conquest", "dispute", "hard_years"], other), "")
	grudge[key] = str(e["id"])


func _raid(pid: String, other: String, year: int) -> void:
	var b := _border(pid, other)
	var key := _pair(pid, other)
	var champions := _living(pid, year, "champion")
	var champion := champions[RngStreams.range_in(rng, 0, champions.size() - 1)]
	var cause := str(grudge[key])
	var target: Dictionary = h.sites[b[1]]
	target["pop"] = maxi(int(target["pop"]) - RngStreams.range_in(rng, 1, 3), 0)
	relation[key] = maxi(int(relation[key]) - 15, -100)
	var loot := ""
	for aid: String in h.artifacts:
		var a: Dictionary = h.artifacts[aid]
		if str(a["people"]) == other and str(a["site"]) == b[1] and not bool(a["lost"]):
			loot = aid
			break
	var e := _event(year, "raid", [pid, other], [b[1]], [champion], loot, cause, "loot" if loot != "" else "")
	_earn(champion, "raid")
	grudge[key] = str(e["id"])
	if loot != "":
		_take(loot, pid, champion, b[1], year, str(e["id"]))
	if int(target["pop"]) <= 0 and _sites_of(other).size() > 1:
		_abandon(b[1], year, str(e["id"]))


func _take(aid: String, pid: String, holder: String, sid: String, year: int, cause: String) -> void:
	var a: Dictionary = h.artifacts[aid]
	var from := str(a["people"])
	a["people"] = pid
	a["holder"] = holder
	a["site"] = _seat(pid)
	_event(year, "taken", [pid, from], [sid], [holder], aid, cause, "")


## A war: the attacker's strength (people and champions) against the site's, with a small draw.
func _war(pid: String, other: String, year: int) -> void:
	var b := _border(pid, other)
	var key := _pair(pid, other)
	var cause := str(grudge[key])
	var attack := _strength(pid, year) + RngStreams.range_in(rng, 0, 6)
	var defence := int(h.sites[b[1]]["pop"]) + 3 * _living(other, year, "champion").size() + RngStreams.range_in(rng, 0, 6)
	relation[key] = maxi(int(relation[key]) - 20, -100)
	var ours := _living(pid, year, "champion")
	var theirs := _living(other, year, "champion")
	var figs: Array = []
	if not ours.is_empty():
		figs.append(ours[0])
	if not theirs.is_empty():
		figs.append(theirs[0])
	if attack > defence:
		var taken := b[1]
		var defenders_seat := _seat(other) == taken
		var e := _event(year, "conquest", [pid, other], [taken], figs, "", cause, "")
		last_war[key] = {"year": year, "event": str(e["id"])}
		grudge[key] = str(e["id"])
		if not ours.is_empty():
			_earn(ours[0], "conquest")
		elif _alive(str(leaders[pid]), year):
			_earn(str(leaders[pid]), "conquest")
		for aid: String in h.artifacts:
			var a: Dictionary = h.artifacts[aid]
			if str(a["site"]) == taken and str(a["people"]) == other and not bool(a["lost"]):
				_take(aid, pid, figs[0] if not figs.is_empty() and str(h.figures[figs[0]]["people"]) == pid else str(leaders[pid]), taken, year, str(e["id"]))
		h.sites[taken]["people"] = pid
		h.sites[taken]["pop"] = maxi(int(h.sites[taken]["pop"]) / 2, 1)
		if not theirs.is_empty():
			_die(theirs[0], year, str(e["id"]), "fell")
		if defenders_seat and _alive(str(leaders.get(other, "")), year) and RngStreams.unit(rng) < 0.5:
			_die(str(leaders[other]), year, str(e["id"]), "fell")
	else:
		var e := _event(year, "battle", [pid, other], [b[1]], figs, "", cause, "held")
		last_war[key] = {"year": year, "event": str(e["id"])}
		grudge[key] = str(e["id"])
		if not theirs.is_empty():
			_earn(theirs[0], "defend")
		if not ours.is_empty() and RngStreams.unit(rng) < 0.5:
			_die(ours[0], year, str(e["id"]), "fell")


func _strength(pid: String, year: int) -> int:
	var total := 0
	for sid in _sites_of(pid):
		total += int(h.sites[sid]["pop"])
	return total / 2 + 3 * _living(pid, year, "champion").size()


func _peace(pid: String, other: String, year: int) -> void:
	var key := _pair(pid, other)
	relation[key] = -5
	var figs: Array = []
	for p in [pid, other]:
		var envoy := _envoy(p, year)
		if envoy != "":
			figs.append(envoy)
	var b := _border(pid, other)
	var e := _event(year, "peace", [pid, other], [b[0]] if not b.is_empty() else [], figs, "", str(last_war[key]["event"]), "")
	if not figs.is_empty():
		_earn(figs[0], "peace")
	last_peace[key] = str(e["id"])
	grudge.erase(key)
	last_war.erase(key)


func _unwed(pid: String, year: int) -> PackedStringArray:
	var out := PackedStringArray()
	for fid in _living(pid, year):
		if str(h.figures[fid]["spouse"]) == "":
			out.append(fid)
	return out


func _marriage(pid: String, other: String, year: int) -> void:
	var a := _unwed(pid, year)
	var b := _unwed(other, year)
	var one := a[RngStreams.range_in(rng, 0, a.size() - 1)]
	var two := b[RngStreams.range_in(rng, 0, b.size() - 1)]
	h.figures[one]["spouse"] = two
	h.figures[two]["spouse"] = one
	var key := _pair(pid, other)
	relation[key] = mini(int(relation[key]) + 25, 100)
	var border := _border(pid, other)
	_event(year, "marriage", [pid, other], [border[0]] if not border.is_empty() else [], [one, two], "", str(last_peace.get(key, _latest(pid, ["trade"], other))), "")


func _held_by(pid: String, year: int) -> PackedStringArray:
	var out := PackedStringArray()
	for aid: String in h.artifacts:
		var a: Dictionary = h.artifacts[aid]
		if str(a["people"]) == pid and not bool(a["lost"]) and _alive(str(a["holder"]), year):
			out.append(aid)
	out.sort()
	return out


func _gift(pid: String, other: String, year: int) -> void:
	var held := _held_by(pid, year)
	var aid := held[RngStreams.range_in(rng, 0, held.size() - 1)]
	var a: Dictionary = h.artifacts[aid]
	var giver := str(a["holder"])
	var to := str(leaders.get(other, ""))
	if not _alive(to, year):
		return
	a["people"] = other
	a["holder"] = to
	a["site"] = _seat(other)
	var key := _pair(pid, other)
	relation[key] = mini(int(relation[key]) + 20, 100)
	_event(year, "gift", [pid, other], [a["site"]], [giver, to], aid, str(last_peace.get(key, _latest(pid, ["marriage", "trade"], other))), "")


func _unshrined(pid: String) -> String:
	for sid in _sites_of(pid):
		if not bool(h.sites[sid]["shrine"]):
			return sid
	return ""


func _shrine(pid: String, year: int) -> void:
	var priests := _living(pid, year, "priest")
	var priest := priests[RngStreams.range_in(rng, 0, priests.size() - 1)]
	var sid := _unshrined(pid)
	h.sites[sid]["shrine"] = true
	_event(year, "shrine", [pid], [sid], [priest], "", _latest(pid, ["hard_years", "battle", "conquest", "death"]), _gloss("nature"))
	_earn(priest, "shrine")


## A smith makes an artifact for their leader, of a material from the site's terrain, named in
## the smith's language.
func _craft(pid: String, year: int, maker: String) -> void:
	if maker == "":
		var smiths := _living(pid, year, "smith")
		maker = smiths[RngStreams.range_in(rng, 0, smiths.size() - 1)]
	var kinds := PackedStringArray(def.artifacts.keys())
	kinds.sort()
	var kind := kinds[RngStreams.range_in(rng, 0, kinds.size() - 1)]
	var sid := _seat(pid)
	var mats: Array = def.artifacts[kind]["materials"][h.sites[sid]["terrain"]]
	var material := str(mats[RngStreams.range_in(rng, 0, mats.size() - 1)])
	var lang: NamingLanguage = langs[pid]
	var gloss := str(def.artifacts[kind]["gloss"])
	var aid := "a%d" % h.artifacts.size()
	var leader := str(leaders[pid])
	var holder := leader if _alive(leader, year) else maker
	# Each retry draws a new meaning, so a name already taken is never built again.
	var picked := {"adj": ""}
	var name := _unique(func() -> String:
		picked["adj"] = _gloss("adjective")
		return lang.word(PackedStringArray([picked["adj"], gloss])))
	var adj := str(picked["adj"])
	h.artifacts[aid] = {"name": name, "meaning": "the %s %s" % [adj, gloss], "kind": kind, "material": material, "maker": maker, "made": "", "holder": holder, "people": pid, "lost": false, "site": sid}
	var e := _event(year, "craft", [pid], [sid], [maker, holder] if holder != maker else [maker], aid, _latest(pid, ["conquest", "battle", "succession", "usurpation", "shrine", "founding"]), "for" if holder != maker else "")
	h.artifacts[aid]["made"] = str(e["id"])
	_earn(maker, "craft")


func _ensure_artifact(year: int) -> void:
	if not h.artifacts.is_empty():
		return
	for pid in h.people_ids():
		if not _sites_of(pid).is_empty():
			var anyone := _living(pid, year)
			var maker := anyone[0] if not anyone.is_empty() else _new_figure(pid, year, "smith", "")
			h.figures[maker]["role"] = "smith" if str(h.figures[maker]["role"]) != "leader" else "leader"
			_craft(pid, year, maker)
			return


## The end of the old world: the realm meets ours. Every artifact still held comes through with
## its holder's people; lost ones lie where they fell.
func _integration(year: int) -> void:
	var last := int(h.events[-1]["year"]) if not h.events.is_empty() else 0
	_event(maxi(year, last), "integration", Array(h.people_ids()), [], [], "", "", "")


func _event(year: int, type: String, peoples: Array, sites: Array, figs: Array, artifact: String, cause: String, outcome: String) -> Dictionary:
	var e := {"id": "e%d" % _ids, "year": year, "type": type, "peoples": peoples.duplicate(), "sites": sites.duplicate(), "figures": figs.duplicate(), "artifact": artifact, "cause": cause, "outcome": outcome, "weight": int(WEIGHTS.get(type, 1)), "chronicle": "", "carving": ""}
	_ids += 1
	h.events.append(e)
	return e
