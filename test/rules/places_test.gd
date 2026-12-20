extends GdUnitTestSuite
## Bones 2, Task 8: the places, their people, and the introduction.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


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


## Puts the hero beside someone (on the free tile nearest them) and replans.
func _beside(w: World, eid: String) -> void:
	var target: Entity = w.active.entities[eid]
	var h := w.active.hero()
	h.pos = Zone.CARRIED
	h.pos = w.active.place_near(h, target.pos)
	w.active.plan_all()


func test_every_zone_builds_and_validates() -> void:
	assert_bool(db.errors.is_empty()).override_failure_message("\n".join(db.errors)).is_true()
	assert_bool(db.blueprints.errors.is_empty()).override_failure_message("\n".join(db.blueprints.errors)).is_true()
	var people := 0
	for zone_id in Zones.ids():
		var z := Zones.build_zone(zone_id, db)
		for eid: String in z.entities:
			var e: Entity = z.entities[eid]
			var talk := e.get_part("Conversation") as Conversation
			if talk != null:
				people += 1
				assert_bool(db.conversations.has(talk.conversation)).override_failure_message(talk.conversation).is_true()
				assert_str(z.name_of(eid)).is_not_equal("Islander")
			assert_bool(PixelSprites.MAPS.has((e.get_part("Render") as Render).sprite)).override_failure_message("no sprite for %s" % eid).is_true()
	assert_int(people).is_equal(4)
	assert_bool(db.quests.has("light_over_rathlin")).is_true()


func test_harbour_start_shows_the_light_and_starts_the_quest() -> void:
	var w := World.new_game(_hero(), db, Zones.START_ZONE, Zones.START_MINUTE)
	assert_str(w.active.id).is_equal("ballycastle_harbour")
	assert_bool(Quests.started(w.hero_data, "light_over_rathlin")).is_true()
	assert_int(w.active.deeds.of_type("the_light").size()).is_equal(1)
	assert_int(Trade.aetherium(w.active, w.active.hero())).is_equal(Zones.START_AETHERIUM)
	assert_str(w.active.name_of("maren")).is_equal("Maren")
	# The hounds can't see the hero yet: the opening gives you a moment to look around.
	for hound in ["terminal_hound", "marina_hound"]:
		assert_str(str(w.active.intent_of(hound)["kind"])).is_not_equal("melee")
	assert_bool(w.active.threat_in_sight(w.active.hero())).is_false()


func test_rowing_and_reaching_brockley_advance_the_introduction() -> void:
	var w := World.new_game(_hero(), db, Zones.START_ZONE, Zones.START_MINUTE)
	var boat: Entity = w.active.entities["currach"]
	w.active.hero().pos = boat.pos + Vector2i(1, 1)
	assert_bool(w.act({"type": "row", "boat": "currach"})["ok"]).is_true()
	assert_bool((w.hero_data.quest_state("light_over_rathlin")["steps_done"] as Array).has("cross_the_sound")).is_true()
	w.active.hero().pos = Vector2i(0, 1)
	w.active.plan_all()
	assert_bool(w.act({"type": "step", "to": Vector2i(-1, 1)})["ok"]).is_true()
	assert_bool((w.hero_data.quest_state("light_over_rathlin")["steps_done"] as Array).has("reach_brockley")).is_true()


func test_claiming_the_heart_finishes_the_introduction() -> void:
	var w := World.new_game(_hero(), db, "brockley", 6 * 60)
	Quests.start(w.hero_data, "light_over_rathlin")
	var heart: Entity = w.active.entities["heart_stone"]
	var warden: Entity = w.active.entities["stone_warden"]
	w.active.hero().pos = heart.pos
	w.active.plan_all()
	assert_bool(TileGrid.is_adjacent(warden.pos, heart.pos)).is_true()
	assert_str(str(w.act({"type": "claim"})["reason"])).is_equal("hostile_beside_you")
	warden.pos = Vector2i(30, 16)  # lured far away
	w.active.plan_all()
	var xp := w.hero_data.xp
	assert_bool(w.act({"type": "claim"})["ok"]).is_true()
	assert_bool(Quests.done(w.hero_data, "light_over_rathlin")).is_true()
	assert_int(w.hero_data.xp - xp).is_equal(100)
	assert_bool(w.hero_data.flags.has("claimed:brockley")).is_true()
	assert_int(w.active.deeds.of_type("claimed").size()).is_equal(1)
	assert_str(str(w.act({"type": "claim"})["reason"])).is_equal("already_claimed")
	w.active.hero().pos = heart.pos + Vector2i(-2, 0)
	assert_str(str(w.act({"type": "claim"})["reason"])).is_equal("no_heart_here")


func test_beasts_will_not_enter_the_heart() -> void:
	var w := World.new_game(_hero(), db, "brockley", 6 * 60)
	var heart: Entity = w.active.entities["heart_stone"]
	var warden: Entity = w.active.entities["stone_warden"]
	w.active.hero().pos = Vector2i(31, 19)
	w.active.lure = heart.pos  # a noise right on the heart
	w.active.plan_all()
	for i in 40:
		w.act({"type": "wait"})
		assert_object(warden.pos).is_not_equal(heart.pos)
	assert_int(TileGrid.distance(warden.pos, heart.pos)).is_equal(1)


func test_siobhan_sells_a_spear() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 7 * 60)
	_beside(w, "siobhan")
	var view := Talk.open(w, "siobhan")
	assert_bool(view["ok"]).override_failure_message(str(view["reason"])).is_true()
	view = Talk.choose(w, "base_trade")
	var spear_id := ""
	for c: Dictionary in view["choices"]:
		if str(c["id"]).begins_with("buy:spear"):
			spear_id = str(c["id"]).trim_prefix("buy:")
			assert_bool(c["enabled"]).is_true()
	assert_str(spear_id).is_not_empty()
	Talk.choose(w, "buy:" + spear_id)
	assert_bool((w.active.hero().get_part("Inventory") as Inventory).items.has(spear_id)).is_true()
	assert_int(Trade.aetherium(w.active, w.active.hero())).is_equal(Zones.START_AETHERIUM - 17)  # Ethera 4: ceil(6 / 0.36)


func test_maren_follows_once_freed() -> void:
	var w := World.new_game(_hero(), db, Zones.START_ZONE, Zones.START_MINUTE)
	_beside(w, "maren")
	var view := Talk.open(w, "maren")
	assert_bool(view["ok"]).override_failure_message(str(view["reason"])).is_true()
	assert_bool(_ids(view).has("freed")).is_false()
	assert_bool(_choice(view, "base_follow")["enabled"]).is_false()
	for hound in ["terminal_hound", "marina_hound"]:
		w.active.hurt(w.active.entities[hound], "head", 99, w.active.hero())
	view = Talk.open(w, "maren")
	view = Talk.choose(w, "freed")
	assert_str(str(view["text"])).starts_with("Thank God.")
	assert_bool(w.hero_data.flags.has("maren_freed")).is_true()
	view = Talk.choose(w, "base_back")
	assert_bool(_choice(view, "base_follow")["enabled"]).is_true()
	Talk.choose(w, "base_follow")
	assert_str((w.active.entities["maren"].get_part("Brain") as Brain).leader()).is_equal(w.active.hero_id)
	assert_str(str(Talk.open(w, "maren")["text"])).is_equal("You got me out of there. I won't forget it.")
