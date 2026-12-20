extends GdUnitTestSuite
## Bones 2, Task 6: conversations as content, the shared base choices, quests and secrets.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


## A one-zone world from rows: H is the hero, letters in `people` are islanders by id.
func _world(rows: Array, people: Dictionary) -> World:
	var w := World.new()
	w.db = db
	w.hero_data = _hero()
	var z := Zone.new()
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.hero_data = w.hero_data
	z.add(Zone.hero_entity(w.hero_data, db), z.grid.markers["H"][0], true)
	for mark: String in people:
		var e := db.blueprints.spawn("islander", str(people[mark]))
		(e.get_part("Render") as Render).name = str(people[mark]).capitalize()
		z.add(e, z.grid.markers[mark][0])
	z.plan_all()
	w.active = z
	return w


func _ids(view: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for c: Dictionary in view.get("choices", []):
		out.append(str(c["id"]))
	return out


func _choice(view: Dictionary, choice_id: String) -> Dictionary:
	for c: Dictionary in view.get("choices", []):
		if str(c["id"]) == choice_id:
			return c
	return {}


func _quest() -> QuestDef:
	var q := QuestDef.new()
	q.id = "test_quest"
	q.name = "A test"
	q.steps = PackedStringArray(["first", "second"])
	q.xp = 100
	return q


func _talker(conv_id: String) -> ConversationDef:
	var c := ConversationDef.new()
	c.id = conv_id
	c.nodes = {
		"start": {
			"text": "Morning.",
			"variants": [{"if": [{"is_dead": "cathal"}], "text": "Cathal's gone. They say who did it."}],
			"choices": [
				{"id": "job", "text": "Can I help?", "if": [{"quest_not_started": "test_quest"}], "do": [{"start_quest": "test_quest"}], "goto": "thanks"},
				{"id": "done", "text": "It's done.", "if": [{"quest_started": "test_quest"}], "do": [{"finish_quest": "test_quest"}, {"allow_follow": true}], "goto": "thanks"},
			],
		},
		"thanks": {"text": "Grand, thanks."},
	}
	return c


func test_base_choices_added_to_every_talker() -> void:
	var w := _world(["Hc.."], {"c": "cathal"})
	var view := Talk.open(w, "cathal")
	assert_bool(view["ok"]).is_true()
	assert_str(str(view["speaker"])).is_equal("Cathal")
	var ids := _ids(view)
	for base in ["base_give", "base_follow", "base_bye"]:
		assert_bool(ids.has(base)).override_failure_message("%s missing from %s" % [base, ids]).is_true()
	assert_str(ids[ids.size() - 1]).is_equal("base_bye")
	assert_bool(Talk.choose(w, "base_bye").get("closed", false)).is_true()
	assert_bool(w.talking.is_empty()).is_true()


func test_cannot_talk_to_hostile_or_distant() -> void:
	var w := _world(["H..c", "s..."], {"c": "cathal", "s": "siobhan"})
	assert_str(str(Talk.open(w, "cathal")["reason"])).is_equal("out_of_reach")
	w.active.add(db.blueprints.spawn("system_ram", "ram"), Vector2i(1, 0))
	assert_str(str(Talk.open(w, "ram")["reason"])).is_equal("cannot_talk")
	w.active.entities["ram"].pos = Vector2i(2, 1)  # out of the way
	(w.active.entities["siobhan"].get_part("Brain") as Brain).add_opinion(w.active.hero_id, -100, "you hurt them", -1)
	assert_str(str(Talk.open(w, "siobhan")["reason"])).is_equal("hostile")


func test_quest_finishes_by_any_route_and_pays_once() -> void:
	db.add_quest(_quest())
	db.add_conversation(_talker("test_talk"))
	var w := _world(["Hc.."], {"c": "cathal"})
	var part := PartRegistry.create("Conversation") as Conversation
	part.conversation = "test_talk"
	w.active.entities["cathal"].add_part(part)
	var view := Talk.open(w, "cathal")
	assert_bool(_ids(view).has("done")).is_false()
	view = Talk.choose(w, "job")
	assert_str(str(view["text"])).is_equal("Grand, thanks.")
	assert_bool(Quests.started(w.hero_data, "test_quest")).is_true()
	assert_str(str(w.hero_data.quest_state("test_quest")["steps_done"])).is_equal("[]")
	var xp := w.hero_data.xp
	view = Talk.open(w, "cathal")
	assert_bool(_ids(view).has("job")).is_false()
	Talk.choose(w, "done")  # skipped both steps: finishing still counts
	assert_int(w.hero_data.xp - xp).is_equal(100)
	assert_bool(Quests.done(w.hero_data, "test_quest")).is_true()
	assert_int(Quests.finish(w.hero_data, db, "test_quest")).is_equal(0)
	assert_int(w.hero_data.xp - xp).is_equal(100)
	assert_int(w.hero_data.journal.of_kind("quest_done").size()).is_equal(1)


func test_unknown_ids_fail_validation() -> void:
	var c := ConversationDef.new()
	c.id = "broken"
	c.nodes = {"start": {"text": "Hi.", "choices": [
		{"id": "a", "text": "Go", "goto": "nowhere"},
		{"id": "b", "text": "Quest", "do": [{"start_quest": "no_such_quest"}]},
		{"id": "c", "text": "Odd", "if": [{"bogus": 1}]},
		{"id": "d", "text": "Item", "do": [{"give_item": "no_such_item"}]},
	]}}
	var errors := db.validate_conversation(c)
	assert_int(errors.size()).is_equal(4)
	assert_bool(db.errors.is_empty()).override_failure_message("\n".join(db.errors)).is_true()


func test_secret_pays_once_and_notes_journal() -> void:
	var w := _world(["Hx.."], {})
	var mark := db.blueprints.spawn("rock", "axe_mark")
	var secret := PartRegistry.create("Secret") as Secret
	secret.note = "Someone worked stone here long before anyone wrote things down."
	mark.add_part(secret)
	w.active.add(mark, Vector2i(1, 0))
	var xp := w.hero_data.xp
	assert_bool(w.act({"type": "examine", "target": "axe_mark"})["ok"]).is_true()
	assert_int(w.hero_data.xp - xp).is_equal(Secret.XP)
	assert_int(w.hero_data.journal.of_kind("secret").size()).is_equal(1)
	w.act({"type": "examine", "target": "axe_mark"})
	assert_int(w.hero_data.xp - xp).is_equal(Secret.XP)


func test_dead_follower_and_trader_are_cleaned_up() -> void:
	var w := _world(["Hcm."], {"c": "cathal", "m": "maren"})
	var maren: Entity = w.active.entities["maren"]
	(maren.get_part("Brain") as Brain).push_goal({"kind": "follow", "leader": w.active.hero_id})
	var bread := db.blueprints.spawn("rock", "cathal_rock")
	w.active.give(w.active.entities["cathal"], bread)
	Talk.open(w, "cathal")
	w.active.hurt(w.active.entities["cathal"], "head", 99, null)
	w.active.hurt(maren, "head", 99, null)
	var view := Talk.choose(w, "base_give")
	assert_bool(view.get("closed", false)).is_true()
	assert_str(str(view["reason"])).is_equal("they_are_dead")
	assert_bool(w.followers_near().is_empty()).is_true()
	assert_object((w.active.entities["cathal_rock"] as Entity).pos).is_equal(Vector2i(1, 0))


func test_follow_needs_friendship_or_permission() -> void:
	db.add_quest(_quest())
	db.add_conversation(_talker("test_talk"))
	var w := _world(["Hc.."], {"c": "cathal"})
	var view := Talk.open(w, "cathal")
	var ask := _choice(view, "base_follow")
	assert_bool(ask["enabled"]).is_false()
	assert_str(str(ask["why"])).is_equal("They need to like you more first (0 of 50).")
	var part := PartRegistry.create("Conversation") as Conversation
	part.conversation = "test_talk"
	w.active.entities["cathal"].add_part(part)
	Talk.open(w, "cathal")
	Talk.choose(w, "job")
	Talk.open(w, "cathal")
	Talk.choose(w, "done")
	view = Talk.open(w, "cathal")
	assert_bool(_choice(view, "base_follow")["enabled"]).is_true()
	view = Talk.choose(w, "base_follow")
	var brain := w.active.entities["cathal"].get_part("Brain") as Brain
	assert_str(brain.leader()).is_equal(w.active.hero_id)
	view = Talk.open(w, "cathal")
	assert_bool(_ids(view).has("base_stay")).is_true()
	assert_bool(_ids(view).has("base_follow")).is_false()
	Talk.choose(w, "base_go_home")
	assert_str(brain.leader()).is_equal("")


func test_conversation_mentions_the_dead() -> void:
	db.add_quest(_quest())
	db.add_conversation(_talker("test_talk"))
	var w := _world(["Hs.."], {"s": "siobhan"})
	var part := PartRegistry.create("Conversation") as Conversation
	part.conversation = "test_talk"
	w.active.entities["siobhan"].add_part(part)
	assert_str(str(Talk.open(w, "siobhan")["text"])).is_equal("Morning.")
	w.dead["cathal"] = {"name": "Cathal", "by": "hero", "zone": "church_bay", "turn": 400}
	assert_str(str(Talk.open(w, "siobhan")["text"])).is_equal("Cathal's gone. They say who did it.")


## Review fix I2: a conversation ends when they are no longer beside you or turn hostile.
func test_talk_closes_when_they_move_away_or_turn_hostile() -> void:
	var w := World.new_game(Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"], db, "church_bay", 7 * 60)
	var z := w.active
	var siobhan: Entity = z.entities["siobhan"]
	z.hero().pos = siobhan.pos + Vector2i(-1, 0)
	z.plan_all()
	assert_bool(Talk.open(w, "siobhan")["ok"]).is_true()
	Talk.choose(w, "base_trade")
	z.hero().pos = siobhan.pos + Vector2i(-5, 0)
	var v := Talk.choose(w, "buy:spear")
	assert_bool(v["ok"]).is_false()
	assert_bool(v["closed"]).is_true()
	assert_str(str(v["reason"])).is_equal("out_of_reach")
	assert_bool(w.talking.is_empty()).is_true()
	z.hero().pos = siobhan.pos + Vector2i(-1, 0)
	assert_bool(Talk.open(w, "siobhan")["ok"]).is_true()
	z.hurt(siobhan, "torso", 1, z.hero())
	v = Talk.choose(w, "base_trade")
	assert_bool(v["closed"]).is_true()
	assert_str(str(v["reason"])).is_equal("hostile")
