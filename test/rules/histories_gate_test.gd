extends GdUnitTestSuite
## The gate for generated histories (docs/plans/histories.md), run as an automated walk: two new
## games with different seeds visit every carved stone and the relic. Each stone tells its
## people's story, the relic is found by searching and tells its own, the journal reads oldest
## first, and the two games tell different pasts with different names.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _walk(seed_value: int) -> Dictionary:
	var hero := Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero
	var w := World.new_game(hero, db, "brockley", 9 * 60, seed_value)
	var read := 0
	var relic_name := ""
	for zid in ["brockley", "church_bay", "east_light", "ballycastle_seafront"]:
		if w.active.id != zid:
			w.enter(zid, Vector2i(1, 10), w.active.now)
		var z := w.active
		for eid: String in z.entities.keys():
			var thing: Entity = z.entities[eid]
			var is_relic := thing.has_part("Relic")
			if not thing.has_part("HistoryMark") and not is_relic:
				continue
			var h := z.hero()
			h.pos = Zone.CARRIED
			h.pos = z.place_near(h, thing.pos)
			z.plan_all()
			if is_relic:
				for i in 6:
					if not z.is_hidden(thing):
						break
					z.act({"type": "search"})
				assert_bool(z.is_hidden(thing)).override_failure_message("the relic stays hidden").is_false()
				relic_name = (thing.get_part("Render") as Render).name
			var before := hero.secrets.size()
			assert_bool(z.act({"type": "examine", "target": eid})["ok"]).is_true()
			assert_int(hero.secrets.size()).is_greater(before)
			read += 1
	var journal := Lore.journal(w.history, hero)
	var years: Array = []
	var texts := PackedStringArray()
	for entry: Dictionary in journal:
		years.append(int(entry["year"]))
		texts.append(str(entry["text"]))
	return {"read": read, "relic": relic_name, "years": years, "text": "\n".join(texts), "names": w.history.peoples.values().map(func(p: Dictionary) -> String: return str(p["name"]))}


func test_two_games_find_every_stone_and_the_relic_and_read_different_pasts() -> void:
	var a := _walk(5)
	var b := _walk(6)
	for walk: Dictionary in [a, b]:
		assert_int(int(walk["read"])).is_equal(6)  # five stones and the relic
		assert_str(str(walk["relic"])).is_not_empty()
		var sorted: Array = (walk["years"] as Array).duplicate()
		sorted.sort()
		assert_array(walk["years"]).is_equal(sorted)
	assert_str(str(a["text"])).is_not_equal(str(b["text"]))
	for n: String in a["names"]:
		assert_bool((b["names"] as Array).has(n)).is_false()
