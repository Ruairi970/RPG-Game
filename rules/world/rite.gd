class_name Rite
extends RefCounted
## The salt rite: Caves of Qud's water ritual, with salt and water because Rathlin has rain to
## spare. The first rite with someone raises your standing with their faction and opens a
## balance with them (up to 150) that you earn by sharing secrets and true gossip, and spend
## on their secret, their training or their company. Kill someone you shared it with and you
## are an oathbreaker.

const NODE := "__rite"
const FIRST_RITE_FRIENDLY := 100
const FIRST_RITE_WARY := 50
const START_BALANCE := 50
const MAX_BALANCE := 150
const SECRET_GAIN := 50
const GOSSIP_GAIN := 100
const SECRET_COST := 50
const LEARN_COST := 50
const FOLLOW_COST := 100
const OATHBREAKER_COST := 150
const LEAST_FEELING := -25  # below this they won't share salt with you
const LORE_STORIES := 3  # old stories one person who knows them will tell
const SHARES_SHOWN := 4  # secrets offered to share at once, newest first, so the list fits
const SHARE_WORDS := 60  # letters of a secret shown in its share choice


static func shared(hero: Hero, npc_id: String) -> bool:
	return hero.rites.has(npc_id)


static func balance(hero: Hero, npc_id: String) -> int:
	return int((hero.rites.get(npc_id, {}) as Dictionary).get("balance", 0))


static func teaches(npc: Entity) -> String:
	var talk := npc.get_part("Conversation") as Conversation
	return talk.teaches if talk != null else ""


## Whether they would share the rite: a named person who doesn't dislike you.
static func offered(w: World, npc: Entity) -> bool:
	var z := w.active
	return npc.has_part("Conversation") and Factions.feeling(z, npc, z.hero()) >= LEAST_FEELING


## The first rite. Returns false if already shared or not offered.
static func begin(w: World, npc: Entity) -> bool:
	var z := w.active
	if shared(w.hero_data, npc.id) or not offered(w, npc):
		return false
	var friendly := Factions.feeling(z, npc, z.hero()) >= Talk.FOLLOW_FEELING
	var faction := Factions.faction_of(z, npc)
	if Factions.REPUTATION_FACTIONS.has(faction):
		w.hero_data.change_reputation(faction, FIRST_RITE_FRIENDLY if friendly else FIRST_RITE_WARY, "you shared salt and water with %s" % z.name_of(npc.id))
	w.hero_data.rites[npc.id] = {"balance": START_BALANCE, "told": [], "shared": []}
	w.hero_data.note("rite", npc.id, {"target": npc.id, "site": z.id, "text": "You shared salt and water with %s." % z.name_of(npc.id)})
	z.deeds.record("rite", z.turn(), {"actor": z.hero_id, "target": npc.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	return true


## The first true thing the world knows that they haven't been told: a death, by whom. "" if none.
static func gossip_for(w: World, npc_id: String) -> String:
	var key := _gossip_key(w, npc_id)
	return str(_gossip(w).get(key, "")) if key != "" else ""


static func _gossip_key(w: World, npc_id: String) -> String:
	var told: Array = (w.hero_data.rites.get(npc_id, {}) as Dictionary).get("told", [])
	for key: String in _gossip(w):
		if key != "dead:" + npc_id and not told.has(key):
			return key
	return ""


## Every death the world remembers, as plain words, keyed so each is told once.
static func _gossip(w: World) -> Dictionary:
	var out := {}
	var z := w.active
	var all := w.dead.duplicate(true)
	all.merge(z.fallen, false)
	for eid: String in all:
		var f: Dictionary = all[eid]
		var by := str(f.get("by", ""))
		var how := ""
		if by == z.hero_id:
			how = ", by your hand"
		elif by != "":
			how = ", killed by %s" % _killer_name(z, all, f, by)
		var place := str(Zones.MAP.get(str(f.get("zone", "")), {}).get("name", str(f.get("zone", ""))))
		out["dead:" + eid] = "%s died at %s%s." % [str(f.get("name", eid)), place, how]
	return out


## Who killed someone, by name: recorded with the death, or known by the living or the dead,
## or else what kind of thing it was.
static func _killer_name(z: Zone, dead: Dictionary, f: Dictionary, by: String) -> String:
	if str(f.get("by_name", "")) != "":
		return str(f["by_name"])
	if z.entities.has(by):
		return z.name_of(by)
	if dead.has(by) and str((dead[by] as Dictionary).get("name", "")) != "":
		return str(dead[by]["name"])
	return "something"


## The rite node's view: {text, choices}.
static func view(w: World, npc: Entity) -> Dictionary:
	var z := w.active
	var hero := w.hero_data
	var bal := balance(hero, npc.id)
	var rite: Dictionary = hero.rites.get(npc.id, {})
	var choices: Array = []
	var talk_part := npc.get_part("Conversation") as Conversation
	var keys := hero.secrets.keys()
	keys.reverse()
	var offered := 0
	var full := bal >= MAX_BALANCE
	for secret_id: String in keys:
		var from := str((hero.secrets[secret_id] as Dictionary).get("from", ""))
		# Someone who knows the old stories already knows them; telling them gains nothing.
		if from == npc.id or (rite.get("shared", []) as Array).has(secret_id) or (talk_part != null and talk_part.lore and secret_id.begins_with(Lore.PREFIX)):
			continue
		if offered >= SHARES_SHOWN:
			break
		offered += 1
		var text := str(hero.secrets[secret_id]["text"])
		if text.length() > SHARE_WORDS:
			text = text.substr(0, SHARE_WORDS).strip_edges() + "..."
		choices.append({"id": "rite_share:" + secret_id, "text": "Share a secret: %s (+%d)" % [text, SECRET_GAIN], "enabled": not full, "why": "" if not full else "Their rite balance is full (%d)." % MAX_BALANCE})
	var gossip := gossip_for(w, npc.id)
	if gossip != "":
		choices.append({"id": "rite_gossip", "text": "Tell them: %s (+%d)" % [gossip, GOSSIP_GAIN], "enabled": true, "why": ""})
	var talk := npc.get_part("Conversation") as Conversation
	if talk != null and talk.secret_id != "" and not hero.secrets.has(talk.secret_id):
		choices.append(_costed("rite_buy_secret", "Ask what they know that no one else does. (-%d)" % SECRET_COST, SECRET_COST, bal))
	if talk != null and talk.lore and int(rite.get("stories", 0)) < LORE_STORIES and not Lore.next_chronicle(w.history, hero).is_empty():
		choices.append(_costed("rite_lore", "Ask about the stones and stories that came with the System. (-%d)" % SECRET_COST, SECRET_COST, bal))
	if talk != null and talk.teaches != "" and hero.skill_rank(talk.teaches) < Hero.SKILL_RANKS.size():
		choices.append(_costed("rite_learn", "Ask them to teach you %s. (-%d)" % [talk.teaches.replace("_", " "), LEARN_COST], LEARN_COST, bal))
	if talk != null and talk.teaches_recipe != "" and not Crafting.knows(hero, z.db, talk.teaches_recipe):
		choices.append(_costed("rite_teach_recipe", "Ask them to show you how to make a %s. (-%d)" % [Crafting.recipe_name(z.db, talk.teaches_recipe), LEARN_COST], LEARN_COST, bal))
	var brain := npc.get_part("Brain") as Brain
	if brain != null and brain.leader() != z.hero_id:
		choices.append(_costed("rite_follow", "Ask them to come with you. (-%d)" % FOLLOW_COST, FOLLOW_COST, bal))
	choices.append({"id": "base_back", "text": "Back.", "enabled": true, "why": ""})
	return {"text": "You share salt and water with %s. Rite balance: %d of %d." % [z.name_of(npc.id), bal, MAX_BALANCE], "choices": choices}


static func _costed(choice_id: String, text: String, cost: int, bal: int) -> Dictionary:
	var ok := bal >= cost
	return {"id": choice_id, "text": text, "enabled": ok, "why": "" if ok else "It needs %d rite balance; you have %d." % [cost, bal]}


## Does a rite choice. Returns the node to show next.
static func choose(w: World, npc: Entity, choice_id: String) -> String:
	var z := w.active
	var hero := w.hero_data
	var rite: Dictionary = hero.rites[npc.id]
	if choice_id.begins_with("rite_share:"):
		var secret_id := choice_id.trim_prefix("rite_share:")
		(rite["shared"] as Array).append(secret_id)
		_add(rite, SECRET_GAIN)
	elif choice_id == "rite_gossip":
		var key := _gossip_key(w, npc.id)
		if key != "":
			(rite["told"] as Array).append(key)
			_add(rite, GOSSIP_GAIN)
	elif choice_id == "rite_buy_secret":
		var talk := npc.get_part("Conversation") as Conversation
		_add(rite, -SECRET_COST)
		learn_secret(z, hero, talk.secret_id, talk.secret_text, npc.id)
	elif choice_id == "rite_lore":
		var e := Lore.next_chronicle(w.history, hero)
		if not e.is_empty() and int(rite.get("stories", 0)) < LORE_STORIES and int(rite["balance"]) >= SECRET_COST:
			rite["stories"] = int(rite.get("stories", 0)) + 1
			_add(rite, -SECRET_COST)
			learn_secret(z, hero, Lore.secret_id(e, "chronicle"), Lore.fragment(w.history, e, "chronicle"), npc.id)
	elif choice_id == "rite_learn":
		_add(rite, -LEARN_COST)
		hero.teach(teaches(npc), "trainer:" + npc.id)
	elif choice_id == "rite_teach_recipe":
		_add(rite, -LEARN_COST)
		var recipe := (npc.get_part("Conversation") as Conversation).teaches_recipe
		if not hero.recipes.has(recipe):
			hero.recipes.append(recipe)
		z.deeds.record("recipe_learned", z.turn(), {"actor": z.hero_id, "target": npc.id, "recipe": recipe, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	elif choice_id == "rite_follow":
		_add(rite, -FOLLOW_COST)
		(npc.get_part("Brain") as Brain).push_goal({"kind": "follow", "leader": z.hero_id})
		z.deeds.record("recruited", z.turn(), {"actor": z.hero_id, "target": npc.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
		z.plan_all()
	return NODE


## Learns a secret: it goes in the journal, and the first time anyone learns it pays 25 XP.
static func learn_secret(z: Zone, hero: Hero, secret_id: String, text: String, from: String) -> void:
	if hero.secrets.has(secret_id):
		return
	hero.secrets[secret_id] = {"text": text, "from": from}
	if hero.note("secret", secret_id, {"target": from, "site": z.id, "text": text}):
		hero.gain_xp(Secret.XP, z.db)


static func _add(rite: Dictionary, amount: int) -> void:
	rite["balance"] = clampi(int(rite["balance"]) + amount, 0, MAX_BALANCE)


## Called when the hero kills someone: an oath broken costs standing with every faction.
static func on_killed_by_hero(z: Zone, hero: Hero, victim_id: String) -> void:
	if hero == null or not hero.rites.has(victim_id):
		return
	hero.flags["oathbreaker"] = true
	for faction: String in Factions.REPUTATION_FACTIONS:
		hero.change_reputation(faction, -OATHBREAKER_COST, "you killed %s, who shared salt with you" % z.name_of(victim_id))
	hero.note("oathbreaker", victim_id, {"target": victim_id, "site": z.id, "text": "You killed %s after sharing salt and water. Everyone hears of it." % z.name_of(victim_id)})
