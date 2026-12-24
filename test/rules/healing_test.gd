extends GdUnitTestSuite
## Q7 rework, task 1: Caves of Qud's natural regeneration (Ruairi 2026-12-24 00:19). Every body
## regenerates (20 + 2 x (Constitution - 4 + Regeneration - 4)) hundredths of a point a turn, into
## its most hurt part, except for 5 turns after it is hurt and while something hostile is in sight.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _zone(rows := PackedStringArray(["..........", "..........", "..........", "H........."])) -> Zone:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN
	z.id = "test_heal"
	z.db = db
	z.grid = TileGrid.from_layout(rows)
	z.hero_data = Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"]
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	z.plan_all()
	z.ticked_turn = z.turn()
	return z


func _torso(z: Zone, e: Entity) -> BodyPart:
	return (e.get_part("Anatomy") as Anatomy).body.part("torso")


func _wait(z: Zone, turns: int) -> void:
	for i in turns:
		z.act({"type": "wait"})


func test_the_rate_follows_constitution_and_regeneration() -> void:
	var z := _zone()
	z.hero_data.attrs["con"] = 4
	z.hero_data.attrs["reg"] = 4
	assert_int(Healing.rate(z, z.hero())).is_equal(20)
	z.hero_data.attrs["con"] = 7
	z.hero_data.attrs["reg"] = 5
	assert_int(Healing.rate(z, z.hero())).is_equal(28)
	z.hero_data.attrs["con"] = 2
	z.hero_data.attrs["reg"] = 2
	assert_int(Healing.rate(z, z.hero())).is_equal(12)
	var other := db.blueprints.spawn("islander", "test_islander")
	z.add(other, Vector2i(5, 1))
	assert_int(Healing.rate(z, other)).is_equal(20)


func test_a_hurt_part_regenerates_outside_battle() -> void:
	var z := _zone()
	z.hero_data.attrs["con"] = 4
	z.hero_data.attrs["reg"] = 4
	var torso := _torso(z, z.hero())
	torso.hp = torso.max_hp - 2
	_wait(z, 9)
	assert_int(torso.hp).is_equal(torso.max_hp - 1)
	_wait(z, 1)
	assert_int(torso.hp).is_equal(torso.max_hp)


func test_the_most_hurt_part_heals_first() -> void:
	var z := _zone()
	var body := (z.hero().get_part("Anatomy") as Anatomy).body
	body.part("torso").hp = body.part("torso").max_hp - 1
	body.part("leg_l").hp = 1
	_wait(z, 5)
	assert_int(body.part("leg_l").hp).is_equal(2)
	assert_int(body.part("torso").hp).is_equal(body.part("torso").max_hp - 1)


func test_being_hurt_stops_regeneration_for_5_turns() -> void:
	var z := _zone()
	var torso := _torso(z, z.hero())
	torso.hp = torso.max_hp - 3
	z.hurt(z.hero(), "torso", 1, z.hero())
	var hurt := torso.hp
	_wait(z, 5)
	assert_int(torso.hp).is_equal(hurt)
	_wait(z, 5)
	assert_int(torso.hp).is_equal(hurt + 1)


func test_nothing_regenerates_with_a_hostile_in_sight() -> void:
	var z := _zone()
	var torso := _torso(z, z.hero())
	torso.hp = torso.max_hp - 2
	var hound := db.blueprints.spawn("rail_hound", "test_hound")
	(hound.get_part("Brain") as Brain).push_goal({"kind": "stay", "at": Vector2i(8, 0)})
	z.add(hound, Vector2i(8, 0))
	z.plan_all()
	assert_bool(Healing.in_battle(z, z.hero())).is_true()
	Healing.tick(z, 20)
	assert_int(torso.hp).is_equal(torso.max_hp - 2)


## Ruairi, 2026-12-24 (card): a crippled limb heals back slowly, about a day of calm at the base
## rate, still anywhere. It comes back at 1 point with a scar; the rest of the body heals as usual.
func test_a_crippled_part_takes_about_a_day_and_heals_with_a_scar() -> void:
	var z := _zone()
	var body := (z.hero().get_part("Anatomy") as Anatomy).body
	var leg := body.part("leg_l")
	leg.hp = 0
	leg.wounds.append("crippled")
	body.part("torso").hp -= 2
	var day := ceili(float(Healing.MEND) / Healing.rate(z, z.hero()))
	assert_int(day).is_between(Zone.TURNS_PER_DAY / 2, Zone.TURNS_PER_DAY * 2)
	Healing.tick(z, 60)
	assert_int(body.part("torso").hp).is_equal(body.part("torso").max_hp)  # the rest heals as usual
	assert_bool(leg.is_crippled()).is_true()
	Healing.tick(z, day - 61)
	assert_bool(leg.is_crippled()).is_true()
	assert_bool(Rest.needs_healing(z, z.hero())).is_true()
	Healing.tick(z, 1)
	assert_int(leg.hp).is_equal(1)
	assert_bool(leg.wounds.has("scar")).is_true()
	assert_bool(leg.wounds.has("crippled")).is_false()


func test_mending_a_crippled_part_survives_a_save() -> void:
	var z := _zone()
	var anatomy := z.hero().get_part("Anatomy") as Anatomy
	anatomy.body.part("leg_l").hp = 0
	Healing.tick(z, 100)
	var again := Anatomy.new()
	again.load_dict(JSON.parse_string(JSON.stringify(anatomy.to_dict())))
	assert_int(again.mend).is_equal(anatomy.mend)
	assert_int(again.mend).is_greater(0)


func test_a_frozen_zone_heals_while_you_are_away() -> void:
	var z := _zone()
	var islander := db.blueprints.spawn("islander", "test_islander")
	z.add(islander, Vector2i(5, 1))
	var torso := _torso(z, islander)
	torso.hp = 1
	z.catch_up(z.now + 200 * Zone.TICKS_PER_TURN)
	assert_int(torso.hp).is_equal(torso.max_hp)
