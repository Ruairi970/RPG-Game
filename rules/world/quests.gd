class_name Quests
extends RefCounted
## Quest state lives on the hero: {quest id: {"steps_done": [...], "done": bool}}.


static func started(hero: Hero, quest_id: String) -> bool:
	return hero.quests.has(quest_id)


static func done(hero: Hero, quest_id: String) -> bool:
	return started(hero, quest_id) and bool(hero.quests[quest_id]["done"])


static func start(hero: Hero, quest_id: String) -> bool:
	if started(hero, quest_id):
		return false
	hero.quests[quest_id] = {"steps_done": [], "done": false}
	return true


## Marks a step done (starting the quest if needed). Returns true if it was new.
static func advance(hero: Hero, quest_id: String, step: String) -> bool:
	start(hero, quest_id)
	var steps: Array = hero.quests[quest_id]["steps_done"]
	if steps.has(step) or done(hero, quest_id):
		return false
	steps.append(step)
	return true


## Finishes a quest by any route and pays its experience the first time. Returns the XP paid.
static func finish(hero: Hero, db: ContentDB, quest_id: String) -> int:
	start(hero, quest_id)
	if done(hero, quest_id):
		return 0
	hero.quests[quest_id]["done"] = true
	var def: QuestDef = db.quests.get(quest_id)
	var xp := def.xp if def != null else 0
	hero.note("quest_done", quest_id, {"target": quest_id, "text": "You finished %s." % (def.name if def != null else quest_id)})
	hero.gain_xp(xp, db)
	return xp
