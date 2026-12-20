extends GdUnitTestSuite
## Q6 Task 7: temperature and fire (Caves of Qud's model). Everything has a temperature (25 at
## rest) and a flame point: lamp oil 250, cloth and wood 300, flesh 400. Heat decays toward 25
## each turn by the larger of a fiftieth of the difference and 5. A lit torch adds 400 where it
## is applied or lands. A burning pool heats what is on it and its flammable neighbours by 150 a
## turn and uses 4 drams of oil. Burning creatures take 1 + (degrees over) / 200 to the torso, and
## 1 to each leg while they stand in fire. Oily takes heat x1.5, wet x0.5; water puts you out.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func _zone(rows: Array) -> Zone:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.hero_data = _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	z.plan_all()
	return z


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func _lit_torch(z: Zone) -> String:
	var torch := TestKit.hand(z, ["torch"])[0]
	_ok(z, {"type": "light", "item": torch})
	return torch


func test_torch_ignites_lamp_oil() -> void:
	var z := _zone([".....", "..H..", "....."])
	var oil := Vector2i(3, 1)
	Liquids.pour(z, oil, "lamp_oil", 32)
	var torch := TestKit.hand(z, ["torch"])[0]
	# An unlit torch does nothing; a lit one is applied to a tile within reach.
	assert_str(str(z.act({"type": "apply", "item": torch, "to": oil})["reason"])).is_equal("not_lit")
	_ok(z, {"type": "light", "item": torch})
	assert_str(str(z.act({"type": "apply", "item": torch, "to": Vector2i(0, 1)})["reason"])).is_equal("out_of_reach")
	_ok(z, {"type": "apply", "item": torch, "to": oil})
	assert_int(Fire.heat_at(z, oil)).is_equal(425)
	assert_bool(Fire.burning(z, oil)).is_true()
	assert_str(Liquids.describe(z, oil)).contains("burning")
	# Water does not burn, however hot.
	Liquids.pour(z, Vector2i(1, 1), "water", 20)
	_ok(z, {"type": "apply", "item": torch, "to": Vector2i(1, 1)})
	assert_bool(Fire.burning(z, Vector2i(1, 1))).is_false()
	# A lit torch thrown onto oil sets it alight too.
	var far := Vector2i(4, 2)
	Liquids.pour(z, far, "lamp_oil", 32)
	_ok(z, {"type": "throw", "item": torch, "to": far})
	assert_bool(Fire.burning(z, far)).is_true()


func test_fire_spreads_along_oil_and_burns_out() -> void:
	var z := _zone(["H......", "......."])
	for x in range(2, 6):
		Liquids.pour(z, Vector2i(x, 1), "lamp_oil", 8)
	Fire.apply(z, Vector2i(2, 1), Fire.TORCH_HEAT, "")
	var reached_far_end := false
	for i in 40:
		Fire.tick(z)
		reached_far_end = reached_far_end or Fire.burning(z, Vector2i(5, 1))
	assert_bool(reached_far_end).is_true()
	for x in range(2, 6):
		assert_bool(Fire.burning(z, Vector2i(x, 1))).is_false()
		assert_int(Liquids.drams(z, Vector2i(x, 1))).is_equal(0)  # the oil is used up
	# The fire never jumps bare ground.
	assert_int(Fire.heat_at(z, Vector2i(2, 0))).is_equal(Fire.REST)
	# Heat decays back to rest; a cold zone keeps no heat records.
	for i in 200:
		Fire.tick(z)
	assert_bool(z.heat.is_empty()).is_true()


func test_burning_damage_by_degrees_over() -> void:
	var z := _zone([".....", "..H..", "....."])
	var hero := z.hero()
	var torso := (hero.get_part("Anatomy") as Anatomy).body.parts["torso"] as BodyPart
	var leg := (hero.get_part("Anatomy") as Anatomy).body.parts["leg_l"] as BodyPart
	Fire.temperature(hero).temperature = 600  # 200 over flesh's 400
	assert_int(Fire.burn_damage(hero)).is_equal(2)
	assert_str(Fire.describe(hero)).is_equal("Burning: 2 a turn")
	var torso_hp := torso.hp
	var leg_hp := leg.hp
	Fire.tick(z)
	assert_int(torso.hp).is_equal(torso_hp - 2)
	assert_int(leg.hp).is_equal(leg_hp)  # no fire underfoot
	# Heat decays by a fiftieth of the difference: 600 - 11.
	assert_int(Fire.temperature(hero).temperature).is_equal(589)
	# Below the flame point nothing burns.
	Fire.temperature(hero).temperature = 399
	assert_int(Fire.burn_damage(hero)).is_equal(0)
	assert_str(Fire.describe(hero)).is_equal("")
	# Standing in a burning pool burns the legs as well.
	Liquids.pour(z, hero.pos, "lamp_oil", 40)
	Fire.apply(z, hero.pos, Fire.TORCH_HEAT, "")
	torso_hp = torso.hp
	Fire.tick(z)
	assert_int(leg.hp).is_equal(leg_hp - 1)
	assert_bool(torso.hp < torso_hp).is_true()


func test_oily_catches_wet_resists() -> void:
	var z := _zone([".....", "..H..", "....."])
	var hero := z.hero()
	Effects.of(hero).add({"kind": "oily", "turns": 10, "liquid": "lamp_oil"})
	Fire.heat(z, hero, 100, "")
	assert_int(Fire.temperature(hero).temperature).is_equal(175)
	Effects.of(hero).remove("oily")
	Fire.temperature(hero).temperature = Fire.REST
	Effects.of(hero).add({"kind": "wet", "turns": 10, "liquid": "water"})
	Fire.heat(z, hero, 100, "")
	assert_int(Fire.temperature(hero).temperature).is_equal(75)
	# So a torch alone sets an oily creature alight (25 + 600) but not a wet one (25 + 200).
	Fire.temperature(hero).temperature = Fire.REST
	Fire.apply(z, hero.pos, Fire.TORCH_HEAT, "")
	assert_bool(Fire.is_burning(hero)).is_false()


func test_water_puts_out_fire() -> void:
	var z := _zone(["..H~", "...."])
	var hero := z.hero()
	Fire.temperature(hero).temperature = 600
	assert_bool(Fire.is_burning(hero)).is_true()
	_ok(z, {"type": "step", "to": Vector2i(3, 0)})
	assert_bool(Fire.is_burning(hero)).is_false()
	assert_int(Fire.temperature(hero).temperature).is_equal(Fire.REST)
	assert_bool(Effects.of(hero).has("wet")).is_true()
	# Heat is credited: a creature set alight by the hero's fire is hurt by the hero.
	var hound := db.blueprints.spawn("rail_hound", "hound")
	z.add(hound, Vector2i(0, 1))
	Liquids.pour(z, hound.pos, "lamp_oil", 30)
	Liquids.coat(z, hound)
	Fire.apply(z, hound.pos, Fire.TORCH_HEAT, z.hero_id)
	assert_bool(Fire.is_burning(hound)).is_true()
	assert_str(Fire.temperature(hound).by).is_equal(z.hero_id)
	# Temperatures and burning pools survive a save.
	var back := Zone.from_dict(JSON.parse_string(JSON.stringify(z.to_dict())), db)
	assert_bool(Fire.burning(back, Vector2i(0, 1))).is_true()
	assert_bool(Fire.is_burning(back.entities["hound"])).is_true()
