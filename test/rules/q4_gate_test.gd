extends GdUnitTestSuite
## The Q4 gate (docs/plans/q4-bones-2.md, Task 10): one scripted run through every promise of
## Bones 2. Positions are staged where a real player would have walked; every effect goes
## through the rules (World.act, Talk, Zone.hurt, SaveStore), never set by hand.

const SAVE_DIR := "user://q4_gate_save"

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


## Puts the hero beside someone (on the free tile nearest them) and replans.
func _beside(w: World, eid: String) -> void:
	var target: Entity = w.active.entities[eid]
	var h := w.active.hero()
	h.pos = Zone.CARRIED
	h.pos = w.active.place_near(h, target.pos)
	w.active.plan_all()


func _ok(result: Dictionary, what: String) -> void:
	assert_bool(bool(result["ok"])).override_failure_message("%s: %s" % [what, str(result.get("reason", ""))]).is_true()


func _choice_starting(view: Dictionary, prefix: String) -> String:
	for c: Dictionary in view.get("choices", []):
		if str(c["id"]).begins_with(prefix):
			return str(c["id"])
	return ""


func test_q4_gate_run() -> void:
	var hero := _hero()
	var w := World.new_game(hero, db, Zones.START_ZONE, Zones.START_MINUTE)

	# 1. The harbour: the light, the quest, Maren shut in by two hounds.
	assert_str(w.active.id).is_equal("ballycastle_harbour")
	assert_bool(Quests.started(hero, "light_over_rathlin")).is_true()
	for hound in ["terminal_hound", "marina_hound"]:
		w.active.hurt(w.active.entities[hound], "head", 99, w.active.hero())
	_beside(w, "maren")
	_ok(Talk.open(w, "maren"), "talk to Maren")
	_ok(Talk.choose(w, "freed"), "free Maren")
	Talk.choose(w, "base_back")
	Talk.choose(w, "base_follow")
	var maren: Entity = w.active.entities["maren"]
	assert_str((maren.get_part("Brain") as Brain).leader()).is_equal(w.active.hero_id)

	# 2. Row the Sound; Maren comes too.
	var boat: Entity = w.active.entities["currach"]
	w.active.hero().pos = w.active.place_near(w.active.hero(), boat.pos)
	maren.pos = Zone.CARRIED
	maren.pos = w.active.place_near(maren, w.active.hero().pos)
	w.active.plan_all()
	_ok(w.act({"type": "row", "boat": "currach"}), "row")
	assert_str(w.active.id).is_equal("church_bay")
	assert_bool(w.active.entities.has("maren")).is_true()
	assert_bool((hero.quest_state("light_over_rathlin")["steps_done"] as Array).has("cross_the_sound")).is_true()

	# 3. Strike Cathal unprovoked: the islanders think less of you, and he remembers why.
	var bay := w.active
	var cathal: Entity = bay.entities["cathal"]
	var siobhan: Entity = bay.entities["siobhan"]
	var siobhan_before := Factions.feeling(bay, siobhan, bay.hero())
	_beside(w, "cathal")
	_ok(w.act({"type": "strike", "target": "cathal", "part": "torso"}), "strike Cathal")
	assert_int(hero.reputation_with("islanders")).is_equal(-Factions.STRIKE_COST)
	assert_int(Factions.feeling(bay, siobhan, bay.hero())).is_less(siobhan_before)
	assert_str("\n".join(Factions.reasons(bay, cathal, bay.hero()))).contains("hurt")

	# 4. Buy a spear from Siobhán (still willing) and give it to Maren, who takes it up.
	_beside(w, "siobhan")
	_ok(Talk.open(w, "siobhan"), "talk to Siobhán")
	var trade := Talk.choose(w, "base_trade")
	var buy := _choice_starting(trade, "buy:spear")
	assert_str(buy).is_not_empty()
	var purse := Trade.aetherium(bay, bay.hero())
	var price := int(Trade.buy_price(bay, siobhan, bay.entities[buy.trim_prefix("buy:")])["price"])
	assert_int(price).is_equal(17)  # Q5: one blow doesn't move your presence; her feeling only gates trade
	assert_bool(Trade.will_trade(bay, siobhan)).is_true()
	Talk.choose(w, buy)
	assert_int(Trade.aetherium(bay, bay.hero())).is_equal(purse - price)
	Talk.choose(w, "base_back")
	Talk.choose(w, "base_bye")
	maren.pos = Zone.CARRIED
	maren.pos = bay.place_near(maren, bay.hero().pos)
	bay.plan_all()
	_ok(Talk.open(w, "maren"), "talk to Maren again")
	Talk.choose(w, "base_give")
	Talk.choose(w, "give:" + buy.trim_prefix("buy:"))
	assert_str((maren.get_part("Inventory") as Inventory).wielded).is_equal(buy.trim_prefix("buy:"))
	assert_str(str(Combat.weapon(maren, bay)["name"])).is_equal("Spear")
	w.talking = {}

	# 5. Kill Cathal, walk to Brockley, save and load: the dead stay dead and are spoken of.
	bay.hurt(cathal, "head", 99, bay.hero())
	assert_bool(bay.is_alive(cathal)).is_false()
	assert_int(hero.reputation_with("islanders")).is_equal(-Factions.STRIKE_COST - Factions.KILL_COST)
	bay.hero().pos = Vector2i(0, 1)
	bay.plan_all()
	_ok(w.act({"type": "step", "to": Vector2i(-1, 1)}), "walk to Brockley")
	assert_str(w.active.id).is_equal("brockley")
	assert_bool((hero.quest_state("light_over_rathlin")["steps_done"] as Array).has("reach_brockley")).is_true()
	assert_int(SaveStore.save_world(SAVE_DIR, hero, RngStreams.new(1), w)).is_equal(OK)
	var loaded := SaveStore.load_world(SAVE_DIR, db)
	assert_bool(bool(loaded["ok"])).is_true()
	w = loaded["world"]
	hero = loaded["hero"]
	assert_str(w.active.id).is_equal("brockley")
	assert_bool(w.dead.has("cathal")).is_true()

	# 6. Claim the heart once the warden is lured off.
	var heart: Entity = w.active.entities["heart_stone"]
	w.active.entities["stone_warden"].pos = Vector2i(30, 16)
	w.active.hero().pos = heart.pos
	w.active.plan_all()
	var xp := hero.xp
	_ok(w.act({"type": "claim"}), "claim the heart")
	assert_bool(Quests.done(hero, "light_over_rathlin")).is_true()
	assert_int(hero.xp - xp).is_equal(100)

	# 7. Back in Church Bay, Cathal is still dead and Siobhán says so.
	w.active.entities["stone_warden"].pos = Vector2i(31, 19)
	w.active.hero().pos = Vector2i(16, 10)
	w.active.plan_all()
	if w.active.threat_in_sight(w.active.hero()):
		w.active.entities["stone_warden"].pos = Vector2i(31, 0)
		w.active.plan_all()
	_ok(w.travel("church_bay"), "travel back to Church Bay")
	assert_str(w.active.id).is_equal("church_bay")
	assert_bool(w.active.is_alive(w.active.entities["cathal"])).is_false()
	_beside(w, "siobhan")
	var view := Talk.open(w, "siobhan")
	_ok(view, "talk to Siobhán after")
	assert_str(str(view["text"])).starts_with("Cathal's dead.")
	for f in ["hero.json", "world.json"]:
		DirAccess.remove_absolute(SAVE_DIR + "/" + f)
	DirAccess.remove_absolute(SAVE_DIR)
