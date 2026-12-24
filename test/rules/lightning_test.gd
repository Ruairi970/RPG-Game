extends GdUnitTestSuite
## Q6 Task 8: lightning. A storm glass (a System relic: one charge, recharged each dawn) fires a
## bolt at a tile in sight within 6. On a dry tile it hits whoever stands there for 5. On a
## conductive tile (water, the sea, a wet creature) it runs through every connected conductive
## tile up to 12 away and hits everyone there for 4, the user included. The preview shows who.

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


func _hound(z: Zone, id: String, at: Vector2i) -> Entity:
	var e := db.blueprints.spawn("rail_hound", id)
	z.add(e, at)
	return e


func _torso(e: Entity) -> int:
	return ((e.get_part("Anatomy") as Anatomy).body.parts["torso"] as BodyPart).hp


func test_dry_bolt_hits_one() -> void:
	var z := _zone(["H........", "........."])
	var glass := TestKit.hand(z, ["storm_glass"])[0]
	var a := _hound(z, "a", Vector2i(4, 0))
	var b := _hound(z, "b", Vector2i(5, 0))
	var shot := Lightning.preview(z, z.hero(), glass, a.pos)
	assert_bool(shot["ok"]).is_true()
	assert_array(shot["hits"]).contains_exactly(["a"])
	assert_int(int(shot["damage"])).is_equal(5)
	var a_hp := _torso(a)
	var b_hp := _torso(b)
	_ok(z, {"type": "discharge", "item": glass, "to": a.pos})
	assert_int(_torso(a)).is_equal(maxi(0, a_hp - 5))
	assert_int(_torso(b)).is_equal(b_hp)
	# One charge: the glass is spent until dawn.
	assert_str(str(z.act({"type": "discharge", "item": glass, "to": b.pos})["reason"])).is_equal("no_charge")
	# Range 6 and in sight.
	(z.entities[glass].get_part("StormGlass") as StormGlass).charges = 1
	assert_str(str(Lightning.preview(z, z.hero(), glass, Vector2i(7, 0))["reason"])).is_equal("too_far")
	var walled := _zone(["H.#..", "..#.."])
	var g2 := TestKit.hand(walled, ["storm_glass"])[0]
	assert_str(str(Lightning.preview(walled, walled.hero(), g2, Vector2i(4, 0))["reason"])).is_equal("out_of_sight")


func test_bolt_runs_through_connected_water() -> void:
	var z := _zone(["H..........", "...........", "..........."])
	var glass := TestKit.hand(z, ["storm_glass"])[0]
	for x in range(3, 9):
		Liquids.pour(z, Vector2i(x, 2), "water", 20)
	var near := _hound(z, "near", Vector2i(3, 2))
	var far := _hound(z, "far", Vector2i(8, 2))
	var dry := _hound(z, "dry", Vector2i(5, 0))
	var shot := Lightning.preview(z, z.hero(), glass, Vector2i(4, 2))
	assert_array(shot["hits"]).contains_exactly_in_any_order(["near", "far"])
	assert_int(int(shot["damage"])).is_equal(4)
	var hp := [_torso(near), _torso(far), _torso(dry)]
	_ok(z, {"type": "discharge", "item": glass, "to": Vector2i(4, 2)})
	assert_int(_torso(near)).is_equal(maxi(0, hp[0] - 4))
	assert_int(_torso(far)).is_equal(maxi(0, hp[1] - 4))
	assert_int(_torso(dry)).is_equal(hp[2])
	# A wet creature on dry ground carries the bolt on, as a step of water would.
	var z2 := _zone(["H..........", "...........", "..........."])
	var g2 := TestKit.hand(z2, ["storm_glass"])[0]
	Liquids.pour(z2, Vector2i(4, 2), "water", 20)
	var wet := _hound(z2, "wet", Vector2i(5, 2))
	Effects.of(wet).add({"kind": "wet", "turns": 10, "liquid": "water"})
	var beyond := _hound(z2, "beyond", Vector2i(6, 2))
	assert_array(Lightning.preview(z2, z2.hero(), g2, Vector2i(4, 2))["hits"]).contains_exactly(["wet"])
	Liquids.pour(z2, Vector2i(6, 2), "water", 20)
	assert_array(Lightning.preview(z2, z2.hero(), g2, Vector2i(4, 2))["hits"]).contains_exactly_in_any_order(["wet", "beyond"])
	# Lamp oil does not carry it.
	Liquids.pour(z2, Vector2i(4, 1), "lamp_oil", 50)
	var oily := _hound(z2, "oily", Vector2i(4, 1))
	assert_array(Lightning.preview(z2, z2.hero(), g2, Vector2i(4, 2))["hits"]).not_contains(["oily"])


func test_bolt_hits_the_user_in_connected_water() -> void:
	var z := _zone(["...........", "..H........", "..........."])
	var glass := TestKit.hand(z, ["storm_glass"])[0]
	for x in range(2, 8):
		Liquids.pour(z, Vector2i(x, 1), "water", 20)
	var hound := _hound(z, "hound", Vector2i(7, 1))
	var shot := Lightning.preview(z, z.hero(), glass, hound.pos)
	assert_array(shot["hits"]).contains_exactly_in_any_order([z.hero_id, "hound"])
	var hero_hp := _torso(z.hero())
	_ok(z, {"type": "discharge", "item": glass, "to": hound.pos})
	assert_int(_torso(z.hero())).is_less(hero_hp)
	# Only up to 12 tiles from where it strikes.
	var long := _zone(["H................", "................."])
	var g2 := TestKit.hand(long, ["storm_glass"])[0]
	for x in range(1, 17):
		Liquids.pour(long, Vector2i(x, 1), "water", 20)
	var close := _hound(long, "close", Vector2i(13, 1))
	var too_far := _hound(long, "too_far", Vector2i(14, 1))
	assert_array(Lightning.preview(long, long.hero(), g2, Vector2i(1, 1))["hits"]).contains_exactly(["close"])
	assert_bool(too_far != null).is_true()


func test_storm_glass_recharges_at_dawn() -> void:
	var z := _zone(["H....", "....."])
	var glass := TestKit.hand(z, ["storm_glass"])[0]
	var sg := z.entities[glass].get_part("StormGlass") as StormGlass
	assert_int(sg.charges).is_equal(1)
	_ok(z, {"type": "discharge", "item": glass, "to": Vector2i(3, 0)})
	assert_int(sg.charges).is_equal(0)
	# Through the evening and night it stays spent.
	z.now = 23 * 60 * Zone.TICKS_PER_TURN
	z.advance()
	assert_int(sg.charges).is_equal(0)
	# Past 06:00 it is charged again.
	z.now = (24 + 6) * 60 * Zone.TICKS_PER_TURN
	z.advance()
	assert_int(sg.charges).is_equal(1)
	# And the charge survives a save.
	sg.charges = 0
	var back := Zone.from_dict(JSON.parse_string(JSON.stringify(z.to_dict())), db)
	assert_int((back.entities[glass].get_part("StormGlass") as StormGlass).charges).is_equal(0)
