extends GdUnitTestSuite
## Q8.1 task 3 (docs/plans/q8-classes.md): six classes written for the grid, offered at the level
## 5 gate with the deed that earned each, and locked ones with plain progress.

var db: ContentDB

const GRID_ACTIONS := ["root", "detonate", "counter", "flurry", "lamp", "burning_glass"]


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(archetype: String) -> Hero:
	var origin := "electrician" if archetype != "breaker" else "butcher"
	return Hero.create(db, "h", "T", origin, "ordinary", PackedStringArray(), "coppervein", archetype)["hero"] as Hero


func _offer(offers: Array, class_id: String) -> Dictionary:
	for o: Dictionary in offers:
		if str(o["id"]) == class_id:
			return o
	return {}


func test_each_archetype_offers_a_baseline_and_an_earned_class_on_the_grid() -> void:
	for arch in ["wildcaller", "breaker", "artificer"]:
		var offers: Array = _hero(arch).class_offers(db)
		assert_int(offers.size()).override_failure_message(arch).is_equal(2)
		var baselines: Array = offers.filter(func(o: Dictionary) -> bool: return bool(o["baseline"]))
		assert_int(baselines.size()).is_equal(1)
	var seen := []
	for cid: String in db.classes:
		var def: ClassDef = db.classes[cid]
		if not def.offered:
			continue
		assert_int(def.actions.size()).is_equal(1)
		assert_bool(GRID_ACTIONS.has(def.actions[0])).override_failure_message(cid).is_true()
		assert_bool(def.passive_text != "" and not def.passive.is_empty()).override_failure_message(cid).is_true()
		seen.append(def.actions[0])
		var old := RegEx.create_from_string("\\b(ranks?|rounds?|fights?)\\b")
		for text in [def.description, def.passive_text, def.trade_off, def.hint]:
			assert_object(old.search(str(text).to_lower())).override_failure_message("%s still speaks of the old fights: %s" % [cid, text]).is_null()
	assert_int(seen.size()).is_equal(6)


func test_a_locked_class_shows_its_hint_and_progress() -> void:
	var hero := _hero("wildcaller")
	hero.note("power_kill", "power_kill|foe1", {"target_kind": "system_ram", "text": "You killed a System ram with the System's power."})
	var storm: Dictionary = _offer(hero.class_offers(db), "stormcaller")
	assert_bool(storm["eligible"]).is_false()
	assert_int(int(storm["progress"][0]["have"])).is_equal(1)
	assert_int(int(storm["progress"][0]["need"])).is_equal(2)
	assert_str(str(storm["hint"])).is_not_empty()
	var root: Dictionary = _offer(hero.class_offers(db), "rootbinder")
	assert_bool(root["eligible"]).is_true()


func test_an_earned_class_names_the_deeds_that_earned_it() -> void:
	var hero := _hero("artificer")
	hero.note("crafted", "crafted|torch", {"target": "torch", "text": "You made your first Torch."})
	hero.note("crafted", "crafted|arrows", {"target": "arrows", "text": "You made your first Arrows."})
	hero.note("modded", "modded|sharp|knife", {"target": "sharp", "text": "You put a Sharp mod on something you carry."})
	var glass: Dictionary = _offer(hero.class_offers(db), "glasswright")
	assert_bool(glass["eligible"]).is_true()
	assert_bool((glass["because"] as PackedStringArray).has("You made your first Torch.")).is_true()


func test_a_class_not_yet_on_offer_cannot_be_taken() -> void:
	var hero := _hero("wildcaller")
	hero.gain_xp(4 * Hero.XP_PER_LEVEL, db)
	assert_bool(_offer(hero.class_offers(db), "hidebound").is_empty()).is_true()
	assert_str(hero.choose_class(db, "hidebound")).is_equal("not_offered")


func test_choosing_at_the_gate_applies_held_levels_and_growth() -> void:
	var hero := _hero("breaker")
	hero.gain_xp(4 * Hero.XP_PER_LEVEL + 150, db)  # 550: level 6 once the class is chosen
	assert_int(hero.level).is_equal(5)
	var before := hero.attrs.duplicate()
	assert_str(hero.choose_class(db, "chain_guard")).is_equal("")
	assert_int(hero.level).is_equal(6)
	var growth: PackedInt32Array = (db.classes["chain_guard"] as ClassDef).growth
	assert_int(int(hero.attrs["str"])).is_equal(int(before["str"]) + growth[0])
	assert_int(int(hero.attrs["con"])).is_equal(int(before["con"]) + growth[2])
	assert_bool(hero.available_actions(db).has("counter")).is_true()


## Choosing in a running world gives the hero on the map the class action and passive at once.
func test_choosing_in_the_world_gives_the_action_on_the_map() -> void:
	var hero := _hero("wildcaller")
	var w := World.new_game(hero, db, "church_bay", 12 * 60)
	hero.gain_xp(4 * Hero.XP_PER_LEVEL, db)
	assert_str(w.choose_class("rootbinder")).is_empty()
	var powers := w.active.hero().get_part("SystemPowers") as SystemPowers
	assert_bool(powers.verbs.has("root")).is_true()
	assert_int(powers.mark_range).is_equal(SystemPowers.MARK_RANGE + 2)
	assert_str(w.choose_class("rootbinder")).is_equal("not_at_gate")
