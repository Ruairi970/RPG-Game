extends GdUnitTestSuite
## Bones 1, Task 3: the first parts (bodies, armour, weapons, speed, items).

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func test_shapes_build_the_right_parts() -> void:
	var q := Body.from_shape("quadruped", {"torso": 4, "limb": 3, "head": 3})
	assert_array(q.parts.keys()).is_equal(["head", "torso", "leg_fl", "leg_fr", "leg_bl", "leg_br"])
	var s := Body.from_shape("pinniped", {"torso": 6, "limb": 4, "head": 4})
	assert_array(s.parts.keys()).is_equal(["head", "torso", "flipper_l", "flipper_r", "tail"])
	assert_int(s.part("torso").max_hp).is_equal(6)
	var h := Body.from_shape("humanoid", {"torso": 8, "limb": 4, "head": 4})
	assert_array(h.parts.keys()).is_equal(["head", "torso", "arm_l", "arm_r", "leg_l", "leg_r"])


func test_a_seal_with_crippled_flippers_cannot_move() -> void:
	var s := Body.from_shape("pinniped", {"torso": 6, "limb": 4, "head": 4})
	assert_bool(s.can_walk()).is_true()
	s.take_damage("flipper_l", 4)
	assert_bool(s.can_walk()).is_true()
	s.take_damage("flipper_r", 4)
	assert_bool(s.can_walk()).is_false()


func test_armor_answers_per_part_with_a_default() -> void:
	var ram := db.blueprints.spawn("system_ram", "ram")
	var armor := ram.get_part("Armor") as Armor
	assert_int(armor.av_for("head")).is_equal(2)
	assert_int(armor.av_for("torso")).is_equal(0)
	var seal := db.blueprints.spawn("seal_bull", "seal")
	assert_int((seal.get_part("Armor") as Armor).av_for("tail")).is_equal(1)


func test_spawned_hound_has_body_speed_and_weapon() -> void:
	var hound := db.blueprints.spawn("rail_hound", "hound_0")
	assert_int((hound.get_part("Speed") as Speed).quickness).is_equal(150)
	assert_int((hound.get_part("MeleeWeapon") as MeleeWeapon).damage).is_equal(1)
	assert_int((hound.get_part("Anatomy") as Anatomy).body.parts.size()).is_equal(6)
	assert_str((hound.get_part("Render") as Render).name).is_equal("Rail hound")


func test_spawned_entities_round_trip_byte_for_byte() -> void:
	for bp_id in ["survivor", "rail_hound", "seal_bull", "rock", "noisemaker", "foghorn", "islander", "system_ram"]:
		var e := db.blueprints.spawn(bp_id, bp_id + "_1")
		assert_object(e).override_failure_message(bp_id).is_not_null()
		var first := JSON.stringify(e.to_dict())
		var copy := Entity.from_dict(JSON.parse_string(first))
		assert_str(JSON.stringify(copy.to_dict())).override_failure_message(bp_id).is_equal(first)
