extends GdUnitTestSuite
## Fixes for what the play-through of the Q7 rework (the real window, 2026-12-24) found in the rules:
## standing beside a stockpile's log stack did not reach its crate, and sleeping unhurt in the
## afternoon woke you in the middle of the night.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _zone(minute: int) -> Zone:
	var z := Zone.new()
	z.now = minute * Zone.TICKS_PER_TURN
	z.id = "test_rework"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(["..............", "..............", "..............", "..............", "..............", "..............", "H............."]))
	z.hero_data = Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"]
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	var heart := db.blueprints.spawn("heart_stone", "heart")
	z.add(heart, Vector2i(6, 3))
	(heart.get_part("Sanctuary") as Sanctuary).claimed_by = z.hero_id
	z.plan_all()
	z.ticked_turn = z.turn()
	return z


func test_you_can_put_things_in_a_stockpile_from_beside_any_part_of_it() -> void:
	var z := _zone(12 * 60)
	var pile := Buildings.raise(z, z.hero_id, "stockpile", Vector2i(2, 2))  # crate (2,2), logs (3,2)
	z.hero().pos = Vector2i(4, 2)  # beside the log stack, two steps from the crate
	z.plan_all()
	var cloth := TestKit.hand(z, ["cloth"])[0]
	assert_bool(z.act({"type": "put", "container": pile.id, "item": cloth})["ok"]).is_true()
	assert_int(Crafting.count(z, pile, "cloth")).is_equal(1)
	assert_bool(z.act({"type": "take", "container": pile.id, "item": cloth})["ok"]).is_true()
	z.hero().pos = Vector2i(6, 2)  # out of reach of every part
	assert_str(str(z.act({"type": "put", "container": pile.id, "item": cloth})["reason"])).is_equal("out_of_reach")


func test_sleeping_unhurt_in_the_afternoon_wakes_at_dawn() -> void:
	var z := _zone(14 * 60 + 49)
	var v := Rest.sleep(z)
	assert_str(str(v["woke"])).is_equal("dawn")
	assert_int(z.minute_of_day()).is_equal(6 * 60)
