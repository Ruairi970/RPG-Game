extends GdUnitTestSuite
## The Q7 gate: two different layouts at Brockley send you out next time with different things.
## Same start both times: the heart claimed, Cathal brought home, the same materials carried, the
## same wounds. Layout A puts the infirmary beside the shelter in the glow and the workbench near
## Cathal's bed. Layout B puts the workbench far from any bed and builds no infirmary. No rule
## names a building or a person: placement, reach and the glow decide it.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _ok(z: Zone, action: Dictionary) -> void:
	var r := z.act(action)
	assert_bool(r["ok"]).override_failure_message("%s failed: %s" % [action, r["reason"]]).is_true()


func _build(z: Zone, kind: String, at: Vector2i, stand: Vector2i) -> Entity:
	z.hero().pos = stand
	z.plan_all()
	_ok(z, {"type": "build", "building": kind, "to": at})
	return Buildings.at(z, at)


## Brockley at 17:00 with the heart claimed, Cathal following and the materials in the pack.
func _start() -> World:
	var hero: Hero = Hero.create(db, "h", "Aoife", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"]
	var w := World.new_game(hero, db, "brockley", 17 * 60)
	var z := w.active
	var heart: Entity = null
	for eid: String in z.entities.keys():
		var e: Entity = z.entities[eid]
		if e.blueprint == "stone_warden":
			z.entities.erase(eid)  # the warden was dealt with on the way in
		elif e.has_part("Sanctuary"):
			heart = e
	z.hero().pos = heart.pos
	z.plan_all()
	_ok(z, {"type": "claim"})
	var cathal: Entity = Zones.build_zone("church_bay", db).entities["cathal"]
	z.add(cathal, z.place_near(cathal, heart.pos + Vector2i(1, 1)))
	(cathal.get_part("Brain") as Brain).push_goal({"kind": "follow", "leader": z.hero_id})
	var kit: Array = []
	for i in 16:
		kit.append("timber")
	for i in 6:
		kit.append("cloth")
	kit.append("scrap_iron")
	TestKit.hand(z, kit)
	z.plan_all()
	return w


## Cathal moves into the shelter and works the workbench if he can reach it from his bed.
func _settle(w: World, bench: Entity) -> bool:
	var z := w.active
	var cathal: Entity = z.entities["cathal"]
	z.hero().pos = z.place_near(z.hero(), cathal.pos + Vector2i(0, 1))
	z.plan_all()
	assert_bool(Talk.open(w, "cathal")["ok"]).is_true()
	Talk.choose(w, "hub_live")
	var work := {}
	for c: Dictionary in Talk.view(w)["choices"]:
		if str(c["id"]) == "hub_work:" + bench.id:
			work = c
	if bool(work.get("enabled", false)):
		Talk.choose(w, "hub_work:" + bench.id)
	w.talking = {}
	return bool(work.get("enabled", false))


## Back from a trip out, hurt (torso down to 3), the survivor lies down on `spot` and sleeps until
## healed. Returns how long it took.
func _sleep_hurt(z: Zone, spot: Vector2i) -> int:
	z.hero().pos = spot
	var anatomy := z.hero().get_part("Anatomy") as Anatomy
	anatomy.body.part("torso").hp = 3
	z.plan_all()
	var v := Rest.sleep(z)
	assert_bool(v["ok"]).is_true()
	assert_str(str(v["woke"])).is_equal("healed")
	return int(v["turns"])


func _to_dawn(z: Zone) -> void:
	while z.minute_of_day() != 6 * 60:
		_ok(z, {"type": "wait"})


func _stock(z: Zone, pile: Entity) -> void:
	z.hero().pos = TestKit.beside(z, pile)
	z.plan_all()
	for item_id in (z.hero().get_part("Inventory") as Inventory).items.duplicate():
		if ["cloth", "timber"].has((z.entities[item_id] as Entity).blueprint):
			_ok(z, {"type": "put", "container": pile.id, "item": item_id})


func test_two_layouts_change_the_next_trip_out() -> void:
	# Layout A: an infirmary in the glow; the workbench near Cathal's bed.
	var a := _start()
	var za := a.active
	var infirmary := _build(za, "infirmary", Vector2i(18, 7), Vector2i(22, 9))
	var shelter_a := _build(za, "shelter", Vector2i(19, 12), Vector2i(18, 12))
	var pile_a := _build(za, "stockpile", Vector2i(23, 12), Vector2i(25, 13))
	var bench_a := _build(za, "workbench", Vector2i(19, 16), Vector2i(18, 16))
	assert_object(infirmary).is_not_null()
	assert_object(shelter_a).is_not_null()
	_stock(za, pile_a)
	assert_bool(_settle(a, bench_a)).is_true()
	var turns_a := _sleep_hurt(za, infirmary.pos)  # on a cot
	_to_dawn(za)
	# Layout B: the same start; no infirmary, and the workbench far from any bed.
	var b := _start()
	var zb := b.active
	var shelter_b := _build(zb, "shelter", Vector2i(19, 12), Vector2i(18, 12))
	var pile_b := _build(zb, "stockpile", Vector2i(23, 12), Vector2i(25, 13))
	var bench_b := _build(zb, "workbench", Vector2i(9, 12), Vector2i(9, 14))
	assert_object(shelter_b).is_not_null()
	_stock(zb, pile_b)
	assert_bool(_settle(b, bench_b)).is_false()
	var turns_b := _sleep_hurt(zb, Vector2i(19, 8))
	_to_dawn(zb)
	# The next trip out: A healed in half the time and has a new torch; B has none.
	assert_int(turns_a * 2).is_between(turns_b - 2, turns_b + 2)
	assert_int(Crafting.count(za, pile_a, "torch")).is_equal(1)
	assert_int(Crafting.count(zb, pile_b, "torch")).is_equal(0)
	assert_str(Hub.work_words(zb, bench_b)).contains("Nobody works it")
	# And the hub keeps all of it after a save.
	var again := World.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), db, a.hero_data)
	var bench_again := Buildings.at(again.active, Vector2i(20, 16))
	assert_object(bench_again).is_not_null()
	assert_str((bench_again.get_part("Building") as Building).worker).is_equal("cathal")
	assert_str(again.active.grid.terrain(Vector2i(19, 12))).is_equal(TileGrid.TIMBER_WALL)
