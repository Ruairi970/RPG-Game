class_name Talk
extends RefCounted
## Runs conversations (Caves of Qud's model). Anyone who can talk has the shared choices on
## their start node: give something, ask them to follow (or give orders once they do), and
## goodbye. Their own ConversationDef, if any, comes first. Talking takes no time.
## The open conversation lives in World.talking = {"npc", "node"}.

const CONDITIONS: PackedStringArray = [
	"quest_at", "quest_not_started", "quest_started", "quest_done", "feeling_at_least",
	"has_item", "is_dead", "flag", "not_flag", "following",
]
const ACTIONS: PackedStringArray = [
	"start_quest", "advance_quest", "finish_quest", "give_item", "take_item", "set_flag",
	"opinion", "allow_follow",
]
const FOLLOW_FEELING := 50
const GIVE_NODE := "__give"
const TRADE_NODE := "__trade"


## Who can talk: people (factions you have standing with) and anyone with a conversation.
static func can_talk(zone: Zone, e: Entity) -> bool:
	return e.has_part("Conversation") or Factions.REPUTATION_FACTIONS.has(Factions.faction_of(zone, e))


## Opens a conversation with someone beside you. Returns the start node's view
## {ok, reason, speaker, text, choices: [{id, text, enabled, why}]}.
static func open(w: World, npc_id: String) -> Dictionary:
	var z := w.active
	var h := z.hero()
	var npc: Entity = z.entities.get(npc_id)
	if h == null or npc == null or npc.pos == Zone.CARRIED:
		return _refuse("no_one_there")
	if not z.is_alive(npc):
		return _refuse("they_are_dead")
	if not can_talk(z, npc):
		return _refuse("cannot_talk")
	if not TileGrid.is_adjacent(h.pos, npc.pos):
		return _refuse("out_of_reach")
	if Factions.hostile(z, npc, h):
		return _refuse("hostile")
	w.talking = {"npc": npc_id, "node": "start"}
	return view(w)


## Why the open conversation can't go on ("" if it can): they must still be alive, beside you
## and not hostile, and you alive.
static func still_open(w: World) -> String:
	if w.talking.is_empty():
		return "not_talking"
	var z := w.active
	var h := z.hero()
	var npc: Entity = z.entities.get(str(w.talking["npc"]))
	if npc == null or not z.is_alive(npc):
		return "they_are_dead"
	if h == null or not z.is_alive(h):
		return "no_hero"
	if npc.pos == Zone.CARRIED or not TileGrid.is_adjacent(h.pos, npc.pos):
		return "out_of_reach"
	if Factions.hostile(z, npc, h):
		return "hostile"
	return ""


## Picks a choice of the open node. Returns the next view, or {closed: true, reason}.
static func choose(w: World, choice_id: String) -> Dictionary:
	if w.talking.is_empty():
		return {"ok": false, "closed": true, "reason": "not_talking"}
	var z := w.active
	var npc: Entity = z.entities.get(str(w.talking["npc"]))
	if npc == null or not z.is_alive(npc):
		w.talking = {}
		return {"ok": false, "closed": true, "reason": "they_are_dead"}
	var still := still_open(w)
	if still != "":
		w.talking = {}
		return {"ok": false, "closed": true, "reason": still}
	var picked: Dictionary = {}
	for c: Dictionary in view(w)["choices"]:
		if str(c["id"]) == choice_id:
			picked = c
	if picked.is_empty() or not bool(picked["enabled"]):
		return {"ok": false, "closed": false, "reason": "not_a_choice"}
	var goto := _do(w, npc, choice_id)
	if goto == "end":
		w.talking = {}
		return {"ok": true, "closed": true, "reason": ""}
	w.talking["node"] = goto
	return view(w)


## The open node as {ok, speaker, text, choices}.
static func view(w: World) -> Dictionary:
	var z := w.active
	var npc: Entity = z.entities[str(w.talking["npc"])]
	var node_id := str(w.talking["node"])
	var out := {"ok": true, "reason": "", "closed": false, "speaker": z.name_of(npc.id), "text": "", "choices": []}
	var choices: Array = []
	if node_id == GIVE_NODE:
		out["text"] = "What will you give %s?" % z.name_of(npc.id)
		var inv := z.hero().get_part("Inventory") as Inventory
		for item_id in inv.items:
			choices.append({"id": "give:" + item_id, "text": "Give %s." % z.name_of(item_id), "enabled": true, "why": ""})
		choices.append({"id": "base_back", "text": "Back.", "enabled": true, "why": ""})
		out["choices"] = choices
		return out
	if node_id == Rite.NODE:
		var rite := Rite.view(w, npc)
		out["text"] = rite["text"]
		out["choices"] = rite["choices"]
		return out
	if node_id == TRADE_NODE:
		var purse := Trade.aetherium(z, z.hero())
		out["text"] = "%s shows you what they have. You have %d aetherium." % [z.name_of(npc.id), purse]
		for item_id in Trade.goods(z, npc):
			var price := Trade.buy_price(z, npc, z.entities[item_id])
			var affordable := purse >= int(price["price"])
			choices.append({"id": "buy:" + item_id, "text": "Buy %s for %d aetherium. (%s)" % [z.name_of(item_id), int(price["price"]), price["why"]], "enabled": affordable, "why": "" if affordable else "You have %d aetherium." % purse})
		for item_id in Trade.sellables(z, z.hero()):
			var offer := Trade.sell_price(z, npc, z.entities[item_id])
			var can_pay := Trade.aetherium(z, npc) >= int(offer["price"])
			choices.append({"id": "sell:" + item_id, "text": "Sell %s for %d aetherium. (%s)" % [z.name_of(item_id), int(offer["price"]), offer["why"]], "enabled": can_pay, "why": "" if can_pay else "%s can't pay that much." % z.name_of(npc.id)})
		choices.append({"id": "base_back", "text": "Back.", "enabled": true, "why": ""})
		out["choices"] = choices
		return out
	var def := _def(w, npc)
	var node: Dictionary = def.nodes.get(node_id, {}) if def != null else {}
	out["text"] = str(node.get("text", "%s looks at you, waiting." % z.name_of(npc.id) if node_id == "start" else ""))
	for v: Dictionary in node.get("variants", []):
		if _holds(w, npc, v.get("if", [])):
			out["text"] = str(v["text"])
			break
	for c: Dictionary in node.get("choices", []):
		if _holds(w, npc, c.get("if", [])):
			choices.append({"id": str(c["id"]), "text": str(c["text"]), "enabled": true, "why": ""})
	if node_id == "start":
		choices.append_array(_base_choices(w, npc))
	elif choices.is_empty():
		choices.append({"id": "base_back", "text": "Back.", "enabled": true, "why": ""})
	out["choices"] = choices
	return out


static func _base_choices(w: World, npc: Entity) -> Array:
	var z := w.active
	var out: Array = []
	var brain := npc.get_part("Brain") as Brain
	if not Trade.goods(z, npc).is_empty():
		var willing := Trade.will_trade(z, npc)
		out.append({"id": "base_trade", "text": "Let's trade.", "enabled": willing, "why": "" if willing else "%s won't deal with you." % z.name_of(npc.id)})
	out.append({"id": "base_give", "text": "Give something.", "enabled": true, "why": ""})
	if Rite.shared(w.hero_data, npc.id):
		out.append({"id": "base_rite_again", "text": "Sit with them over salt and water again.", "enabled": true, "why": ""})
	elif npc.has_part("Conversation"):
		var offered := Rite.offered(w, npc)
		out.append({"id": "base_rite", "text": "Share salt and water with them.", "enabled": offered, "why": "" if offered else "They dislike you too much."})
	if brain != null and brain.leader() == z.hero_id:
		if str(brain.top_goal().get("kind", "")) == "stay":
			out.append({"id": "base_resume", "text": "Come with me again.", "enabled": true, "why": ""})
		else:
			out.append({"id": "base_stay", "text": "Wait here.", "enabled": true, "why": ""})
		out.append({"id": "base_go_home", "text": "Go home; thanks for coming.", "enabled": true, "why": ""})
	elif brain != null:
		var feeling := Factions.feeling(z, npc, z.hero())
		var allowed := feeling >= FOLLOW_FEELING or w.hero_data.flags.has("will_follow:" + npc.id) or Hub.home_of(z, npc.id) != null
		out.append({"id": "base_follow", "text": "Will you come with me?", "enabled": allowed,
			"why": "" if allowed else "They need to like you more first (%d of %d)." % [feeling, FOLLOW_FEELING]})
	out.append_array(Hub.choices(w, npc))
	out.append({"id": "base_bye", "text": "Goodbye.", "enabled": true, "why": ""})
	return out


## Does a choice and returns the node to go to next.
static func _do(w: World, npc: Entity, choice_id: String) -> String:
	var z := w.active
	var brain := npc.get_part("Brain") as Brain
	if Hub.choose(w, npc, choice_id):
		return "start"
	match choice_id:
		"base_bye":
			return "end"
		"base_back":
			return "start"
		"base_give":
			return GIVE_NODE
		"base_trade":
			return TRADE_NODE
		"base_rite":
			Rite.begin(w, npc)
			return Rite.NODE
		"base_rite_again":
			return Rite.NODE
		"base_follow":
			if Hub.home_of(z, npc.id) != null:
				z.deeds.record("moved_out", z.turn(), {"actor": z.hero_id, "target": npc.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
			Hub.move_out(z, npc.id)
			brain.push_goal({"kind": "follow", "leader": z.hero_id})
			z.deeds.record("recruited", z.turn(), {"actor": z.hero_id, "target": npc.id, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
			z.plan_all()
			return "start"
		"base_stay":
			brain.push_goal({"kind": "stay", "at": npc.pos})
			z.plan_all()
			return "start"
		"base_resume":
			brain.clear_goals("stay")
			z.plan_all()
			return "start"
		"base_go_home":
			brain.clear_goals()
			z.plan_all()
			return "start"
	if choice_id.begins_with("rite_"):
		return Rite.choose(w, npc, choice_id)
	if choice_id.begins_with("buy:"):
		Trade.buy(w, npc.id, choice_id.trim_prefix("buy:"))
		return TRADE_NODE
	if choice_id.begins_with("sell:"):
		Trade.sell(w, npc.id, choice_id.trim_prefix("sell:"))
		return TRADE_NODE
	if choice_id.begins_with("give:"):
		give(w, npc, choice_id.trim_prefix("give:"))
		return "start"
	var def := _def(w, npc)
	var node: Dictionary = def.nodes.get(str(w.talking["node"]), {}) if def != null else {}
	for c: Dictionary in node.get("choices", []):
		if str(c["id"]) == choice_id:
			for action: Dictionary in c.get("do", []):
				_act(w, npc, action)
			return str(c.get("goto", "start"))
	return "start"


## Hands a carried item to someone (unwielding it first). They take up a better weapon.
static func give(w: World, npc: Entity, item_id: String) -> bool:
	var z := w.active
	var inv := z.hero().get_part("Inventory") as Inventory
	if not inv.items.has(item_id):
		return false
	var item: Entity = z.entities[item_id]
	inv.take_out(item_id)
	z.deeds.record("gave", z.turn(), {"actor": z.hero_id, "target": npc.id, "item": item.blueprint, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	z.give(npc, item)  # stacks such as aetherium merge into theirs
	if item.has_part("MeleeWeapon"):
		z.consider_wielding(npc)  # a gift of coin doesn't make a trader arm herself from her stock
	return true


static func _act(w: World, npc: Entity, action: Dictionary) -> void:
	var z := w.active
	var hero := w.hero_data
	for key: String in action:
		var value: Variant = action[key]
		match key:
			"start_quest":
				Quests.start(hero, str(value))
			"advance_quest":
				Quests.advance(hero, str(value[0]), str(value[1]))
			"finish_quest":
				Quests.finish(hero, w.db, str(value))
			"set_flag":
				hero.flags[str(value)] = true
			"allow_follow":
				hero.flags["will_follow:" + npc.id] = true
			"opinion":
				(npc.get_part("Brain") as Brain).add_opinion(z.hero_id, int(value[0]), str(value[1]), -1)
			"give_item":
				var item := _carried(z, npc, str(value))
				if item == null:
					item = w.db.blueprints.spawn(str(value), "%s_from_%s_%d" % [value, npc.id, z.entities.size()])
					z.give(npc, item)
				(npc.get_part("Inventory") as Inventory).take_out(item.id)
				(z.hero().get_part("Inventory") as Inventory).items.append(item.id)
			"take_item":
				var item := _carried(z, z.hero(), str(value))
				if item != null:
					give(w, npc, item.id)
	z.plan_all()


static func _carried(z: Zone, holder: Entity, blueprint: String) -> Entity:
	var inv := holder.get_part("Inventory") as Inventory
	if inv == null:
		return null
	for item_id in inv.items:
		var item: Entity = z.entities.get(item_id)
		if item != null and item.blueprint == blueprint:
			return item
	return null


static func _holds(w: World, npc: Entity, conditions: Array) -> bool:
	var z := w.active
	var hero := w.hero_data
	for cond: Dictionary in conditions:
		for key: String in cond:
			var value: Variant = cond[key]
			var ok := true
			match key:
				"quest_at":
					ok = Quests.started(hero, str(value[0])) and (hero.quests[str(value[0])]["steps_done"] as Array).has(str(value[1]))
				"quest_not_started":
					ok = not Quests.started(hero, str(value))
				"quest_started":
					ok = Quests.started(hero, str(value)) and not Quests.done(hero, str(value))
				"quest_done":
					ok = Quests.done(hero, str(value))
				"feeling_at_least":
					ok = Factions.feeling(z, npc, z.hero()) >= int(value)
				"has_item":
					ok = _carried(z, z.hero(), str(value)) != null
				"is_dead":
					ok = w.dead.has(str(value)) or z.fallen.has(str(value))
				"flag":
					ok = hero.flags.has(str(value))
				"not_flag":
					ok = not hero.flags.has(str(value))
				"following":
					ok = ((npc.get_part("Brain") as Brain).leader() == z.hero_id) == bool(value)
			if not ok:
				return false
	return true


static func _def(w: World, npc: Entity) -> ConversationDef:
	var part := npc.get_part("Conversation") as Conversation
	if part == null:
		return null
	return w.db.conversations.get(part.conversation)


static func _refuse(reason: String) -> Dictionary:
	return {"ok": false, "closed": true, "reason": reason, "speaker": "", "text": "", "choices": []}
