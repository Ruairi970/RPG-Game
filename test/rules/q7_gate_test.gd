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


## Brockley at 17:00 with the heart claimed, Cathal following, the materials in the pack, and the
## survivor hurt (torso down to 3, the left arm crippled).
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
	TestKit.hand(z, ["timber", "timber", "timber", "timber", "timber", "timber", "timber", "timber", "timber",
		"cloth", "cloth", "cloth", "cloth", "scrap_iron"])
	var body := (z.hero().get_part("Anatomy") as Anatomy).body
	body.part("torso").hp = 3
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


func _sleep(w: World, shelter: Entity) -> void:
	var z := w.active
	z.hero().pos = z.place_near(z.hero(), shelter.pos + Vector2i(-1, 0))
	z.plan_all()
	while z.minute_of_day() < 18 * 60 and z.minute_of_day() >= 6 * 60:
		_ok(z, {"type": "wait"})
	_ok(z, {"type": "sleep", "target": shelter.id})


func test_two_layouts_change_the_next_trip_out() -> void:
	# Layout A
	var a := _start()
	var za := a.active
	var infirmary := _build(za, "infirmary", Vector2i(21, 9), Vector2i(22, 9))
	var shelter_a := _build(za, "shelter", Vector2i(21, 10), Vector2i(22, 10))
	var pile_a := _build(za, "stockpile", Vector2i(23, 10), Vector2i(22, 10))
	var bench_a := _build(za, "workbench", Vector2i(20, 11), Vector2i(20, 10))
	assert_object(infirmary).is_not_null()
	for bp in ["cloth", "timber"]:
		var item := Crafting.count(za, za.hero(), bp)
		assert_int(item).is_greater(0)
	# What is left in the pack goes into the stockpile.
	za.hero().pos = Vector2i(22, 10)
	for item_id in (za.hero().get_part("Inventory") as Inventory).items.duplicate():
		if ["cloth", "timber"].has((za.entities[item_id] as Entity).blueprint):
			_ok(za, {"type": "put", "container": pile_a.id, "item": item_id})
	assert_bool(_settle(a, bench_a)).is_true()
	_sleep(a, shelter_a)
	# Layout B: the same start, a different plan.
	var b := _start()
	var zb := b.active
	var shelter_b := _build(zb, "shelter", Vector2i(21, 10), Vector2i(22, 10))
	var pile_b := _build(zb, "stockpile", Vector2i(23, 10), Vector2i(22, 10))
	var bench_b := _build(zb, "workbench", Vector2i(12, 10), Vector2i(13, 10))
	zb.hero().pos = Vector2i(22, 10)
	for item_id in (zb.hero().get_part("Inventory") as Inventory).items.duplicate():
		if ["cloth", "timber"].has((zb.entities[item_id] as Entity).blueprint):
			_ok(zb, {"type": "put", "container": pile_b.id, "item": item_id})
	assert_bool(_settle(b, bench_b)).is_false()
	_sleep(b, shelter_b)
	# The next morning: A sends you out healed with a new torch; B, still hurt and with none.
	var torso_a := ((za.hero().get_part("Anatomy") as Anatomy).body).part("torso")
	var torso_b := ((zb.hero().get_part("Anatomy") as Anatomy).body).part("torso")
	assert_int(za.minute_of_day()).is_equal(6 * 60)
	assert_int(torso_a.hp).is_equal(torso_a.max_hp)
	assert_int(torso_b.hp).is_equal(5)
	assert_int(Crafting.count(za, pile_a, "torch")).is_equal(1)
	assert_int(Crafting.count(zb, pile_b, "torch")).is_equal(0)
	assert_str(Hub.work_words(zb, bench_b)).contains("Nobody works it")
	# And the hub keeps both after a save.
	var again := World.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), db, a.hero_data)
	assert_object(Buildings.at(again.active, Vector2i(20, 11))).is_not_null()
	assert_str((Buildings.at(again.active, Vector2i(20, 11)).get_part("Building") as Building).worker).is_equal("cathal")
