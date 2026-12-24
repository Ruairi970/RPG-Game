extends GdUnitTestSuite
## Progression pivot rules (docs/design/progression.md): attributes, the class gate,
## the My Path journal and deed-earned classes. These rules are view-independent.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _wildcaller(allocation: Dictionary = {}) -> Hero:
	var made := Hero.create(db, "h", "Test", "electrician", "ordinary", PackedStringArray(), "coppervein", "wildcaller", allocation)
	assert_bool(made["ok"]).override_failure_message(str(made["error"])).is_true()
	return made["hero"]


func _place_all(hero: Hero, key: String) -> void:
	while hero.unspent > 0:
		hero.draft_point(key)
	hero.confirm_points(db)


func test_content_validates() -> void:
	assert_array(Array(db.errors)).is_empty()
	assert_int(db.classes.size()).is_equal(7)  # six on offer (Q8.1) and Hidebound held back


func test_every_origin_opens_two_archetypes() -> void:
	for origin in db.options_of(CreationOption.KIND_ORIGIN):
		assert_int(db.archetypes_for(origin).size()).override_failure_message(origin).is_equal(2)


func test_archetype_must_match_aspects() -> void:
	var made := Hero.create(db, "h", "T", "electrician", "ordinary", PackedStringArray(), "coppervein", "breaker")
	assert_bool(made["ok"]).is_false()
	assert_str(made["error"]).is_equal("archetype_not_open")


func test_creation_points_and_allocation_undo() -> void:
	var hero := _wildcaller({"eth": 2})
	assert_int(hero.unspent).is_equal(3)
	assert_int(Attributes.total(hero.attrs)).is_equal(22)
	assert_str(hero.draft_point("str")).is_equal("")
	assert_str(hero.undraft_point("str")).is_equal("")
	assert_int(hero.unspent).is_equal(3)
	assert_str(hero.undraft_point("str")).is_equal("nothing_placed")
	assert_bool(Hero.create(db, "h", "T", "electrician", "ordinary", PackedStringArray(), "coppervein", "wildcaller", {"str": 6})["ok"]).is_false()


func test_growth_arithmetic_through_level_twelve() -> void:
	var hero := _wildcaller()
	assert_int(Attributes.total(hero.attrs)).is_equal(25)  # 20 + 5 free
	hero.gain_xp(4 * Hero.XP_PER_LEVEL, db)
	assert_int(hero.level).is_equal(5)
	assert_int(hero.unspent).is_equal(8)  # 2 per level for 2-5
	_place_all(hero, "con")
	assert_int(Attributes.total(hero.attrs)).is_equal(33)
	assert_str(hero.choose_class(db, "rootbinder")).is_equal("")
	hero.gain_xp(7 * Hero.XP_PER_LEVEL, db)
	assert_int(hero.level).is_equal(12)
	# 33 + 5 a level for 6-12. Specialisation (+2 a level from 10) comes in P4 and makes 74.
	assert_int(Attributes.total(hero.attrs)).is_equal(68)
	hero.gain_xp(1000, db)
	assert_int(hero.level).is_equal(Hero.LEVEL_CAP)


func test_class_gate_holds_xp_until_a_class_is_chosen() -> void:
	var hero := _wildcaller()
	hero.gain_xp(6 * Hero.XP_PER_LEVEL, db)
	assert_int(hero.level).is_equal(Hero.CLASS_GATE)
	assert_bool(hero.at_class_gate()).is_true()
	assert_int(hero.xp).is_equal(600)  # kept, not lost
	assert_str(hero.choose_class(db, "rootbinder")).is_equal("")
	assert_int(hero.level).is_equal(7)
	assert_str(hero.choose_class(db, "rootbinder")).is_equal("not_at_gate")


func test_no_class_before_the_gate_or_outside_the_archetype() -> void:
	var hero := _wildcaller()
	assert_str(hero.choose_class(db, "rootbinder")).is_equal("not_at_gate")
	hero.gain_xp(4 * Hero.XP_PER_LEVEL, db)
	assert_str(hero.choose_class(db, "chain_guard")).is_equal("not_your_archetype")


func test_no_special_deeds_still_get_the_baseline() -> void:
	var hero := _wildcaller()
	hero.gain_xp(4 * Hero.XP_PER_LEVEL, db)
	for class_id in db.classes_of("wildcaller"):
		var check := ClassRules.check(db.classes[class_id], hero.journal)
		assert_bool(check["eligible"]).override_failure_message(class_id).is_equal(class_id == "rootbinder")
	assert_str(hero.choose_class(db, "stormcaller")).is_equal("not_earned")
	assert_str(hero.choose_class(db, "rootbinder")).is_equal("")
	assert_bool(hero.available_actions(db).has("root")).is_true()


func test_same_start_different_deeds_open_different_classes() -> void:
	var protector := _wildcaller()
	protector.note("bond_created", "seal_pup", {"site": "platform", "target": "seal_pup", "text": "You calmed the stranded seal pup."})
	protector.note("ally_protected", "platform:seal_pup", {"site": "platform", "target": "seal_pup", "text": "You took the seal bull's blow for the pup."})
	var caster := _wildcaller()
	caster.note("power_kill", "power_kill|foe1", {"target_kind": "system_ram", "text": "You killed a System ram with the System's power."})
	caster.note("power_kill", "power_kill|foe2", {"target_kind": "rail_hound", "text": "You killed a rail hound with the System's power."})
	var hidebound: ClassDef = db.classes["hidebound"]
	var stormcaller: ClassDef = db.classes["stormcaller"]
	assert_bool(ClassRules.check(hidebound, protector.journal)["eligible"]).is_true()
	assert_bool(ClassRules.check(stormcaller, protector.journal)["eligible"]).is_false()
	assert_bool(ClassRules.check(hidebound, caster.journal)["eligible"]).is_false()
	assert_bool(ClassRules.check(stormcaller, caster.journal)["eligible"]).is_true()
	var because: PackedStringArray = ClassRules.check(hidebound, protector.journal)["because"]
	assert_bool(because.has("You took the seal bull's blow for the pup.")).is_true()


func test_protection_before_the_bond_does_not_count() -> void:
	var hero := _wildcaller()
	hero.note("ally_protected", "platform:seal_pup", {"site": "platform"})
	hero.note("bond_created", "seal_pup", {"site": "platform"})
	var check := ClassRules.check(db.classes["hidebound"], hero.journal)
	assert_bool(check["eligible"]).is_false()
	assert_int(int(check["progress"][1]["have"])).is_equal(0)


func test_repeated_deeds_never_add_credit() -> void:
	var hero := _wildcaller()
	assert_bool(hero.note("power_kill", "power_kill|foe1", {"target_kind": "system_ram"})).is_true()
	assert_bool(hero.note("power_kill", "power_kill|foe1", {"target_kind": "system_ram"})).is_false()
	var check := ClassRules.check(db.classes["stormcaller"], hero.journal)
	assert_int(int(check["progress"][0]["have"])).is_equal(1)


func test_deeds_after_the_class_do_not_count_for_classes() -> void:
	var hero := _wildcaller()
	hero.gain_xp(4 * Hero.XP_PER_LEVEL, db)
	hero.choose_class(db, "rootbinder")
	hero.note("power_kill", "power_kill|foe1", {"target_kind": "system_ram"})
	hero.note("power_kill", "power_kill|foe2", {"target_kind": "rail_hound"})
	assert_bool(ClassRules.check(db.classes["stormcaller"], hero.journal)["eligible"]).is_false()


func test_energy_bottleneck_matches_the_brief() -> void:
	var values := Attributes.base()
	values["reg"] = 8
	var mind2 := Attributes.derive(values, {}, {"mind": 2, "soul": 0})
	assert_int(int(mind2["gathered"])).is_equal(11)
	assert_int(int(mind2["processed"])).is_equal(6)
	assert_int(int(mind2["restored"])).is_equal(6)
	assert_int(int(Attributes.derive(values, {}, {"mind": 3, "soul": 0})["restored"])).is_equal(6)
	assert_int(int(Attributes.derive(values, {}, {"mind": 2, "soul": 1})["restored"])).is_equal(9)


func test_base_attributes_keep_the_old_body() -> void:
	var d := Attributes.derive(Attributes.base())
	assert_int(int(d["torso"])).is_equal(8)
	assert_int(int(d["head"])).is_equal(4)
	assert_int(int(d["limb"])).is_equal(4)
	assert_int(int(d["strike"])).is_equal(2)
	assert_int(int(d["speed"])).is_equal(4)


func test_switching_forms_a_hundred_times_gains_nothing() -> void:
	var hero := _wildcaller()
	hero.body.take_damage("torso", 3)
	var attrs_before := hero.attrs.duplicate()
	var hp_before := hero.body.part("torso").hp
	var max_before := hero.body.part("torso").max_hp
	for i in 100:
		hero.form = ["hunter", "shell", "ordinary"][i % 3]
		hero.refresh_body(db)
		assert_int(hero.body.part("torso").hp).is_less_equal(hp_before)
	hero.form = "ordinary"
	hero.refresh_body(db)
	assert_dict(hero.attrs).is_equal(attrs_before)
	assert_int(hero.body.part("torso").max_hp).is_equal(max_before)
	assert_int(hero.body.part("torso").hp).is_less_equal(hp_before)


func test_progression_survives_a_save_round_trip() -> void:
	var hero := _wildcaller()
	hero.note("bond_created", "seal_pup", {"site": "platform", "text": "calmed"})
	hero.gain_xp(4 * Hero.XP_PER_LEVEL, db)
	hero.draft_point("dex")
	var copy := Hero.from_dict(JSON.parse_string(JSON.stringify(hero.to_dict())))
	assert_dict(copy.attrs).is_equal(hero.attrs)
	assert_dict(copy.draft).is_equal(hero.draft)
	assert_int(copy.unspent).is_equal(hero.unspent)
	assert_str(copy.archetype_id).is_equal("wildcaller")
	assert_bool(copy.at_class_gate()).is_true()
	assert_int(copy.journal.entries.size()).is_equal(hero.journal.entries.size())
	assert_bool(copy.note("bond_created", "seal_pup", {})).is_false()


# --- Qud's experience mix (Bones 1, Task 9) ----------------------------------------------

func test_creatures_far_below_you_pay_nothing() -> void:
	var hero := _wildcaller()
	hero.level = 5
	assert_int(hero.kill_xp(2)).is_equal(0)
	assert_int(hero.kill_xp(5)).is_equal(15)
	assert_int(hero.kill_xp(7)).is_equal(25)


func test_first_visit_pays_once_even_after_reload() -> void:
	var hero := _wildcaller()
	assert_int(hero.visit("church_bay")).is_equal(Hero.FIRST_VISIT_XP)
	assert_int(hero.xp).is_equal(25)
	var back := Hero.from_dict(JSON.parse_string(JSON.stringify(hero.to_dict())))
	assert_int(back.visit("church_bay")).is_equal(0)
	assert_int(back.xp).is_equal(25)
	assert_int(back.visit("east_light")).is_equal(25)


func test_entering_a_zone_and_killing_there_pays_experience() -> void:
	var hero := _wildcaller()
	var z := Zones.build("platform", hero, db)
	assert_int(hero.xp).is_equal(Hero.FIRST_VISIT_XP)
	var hound: Entity = z.entities["rail_hound_0"]
	z.hurt(hound, "head", 99, z.hero())
	assert_int(hero.xp).is_equal(Hero.FIRST_VISIT_XP + hero.kill_xp((hound.get_part("Brain") as Brain).level))
	Zones.build("platform", hero, db)
	assert_int(hero.xp).is_equal(Hero.FIRST_VISIT_XP + hero.kill_xp(1))
