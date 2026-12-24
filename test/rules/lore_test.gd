extends GdUnitTestSuite
## Generated histories in the game (docs/plans/histories.md, tasks 5 and 6): carved stones, the
## relic, the salt rite, the world seed and saves.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func _world(zone_id: String, seed_value := 31) -> World:
	return World.new_game(_hero(), db, zone_id, 9 * 60, seed_value)


func _carvings(z: Zone) -> Array[Entity]:
	var out: Array[Entity] = []
	for eid: String in z.entities:
		if (z.entities[eid] as Entity).has_part("HistoryMark"):
			out.append(z.entities[eid])
	out.sort_custom(func(a: Entity, b: Entity) -> bool: return a.id < b.id)
	return out


func _examine(z: Zone, thing: Entity) -> Dictionary:
	var h := z.hero()
	h.pos = Zone.CARRIED
	h.pos = z.place_near(h, thing.pos)
	return z.act({"type": "examine", "target": thing.id})


func _history_secrets(hero: Hero) -> PackedStringArray:
	var out := PackedStringArray()
	for sid: String in hero.secrets:
		if sid.begins_with("history:"):
			out.append(sid)
	return out


func test_each_game_has_its_own_history_from_its_seed() -> void:
	var a := _world("brockley", 1)
	var b := _world("brockley", 2)
	assert_object(a.history).is_not_null()
	assert_str(JSON.stringify(a.history.to_dict())).is_not_equal(JSON.stringify(b.history.to_dict()))
	assert_object(a.active.history).is_same(a.history)


func test_a_carving_tells_its_people_s_most_notable_event_for_xp_once() -> void:
	var w := _world("brockley")
	var z := w.active
	var stone := _carvings(z)[0]
	var mark := stone.get_part("HistoryMark") as HistoryMark
	var people := w.history.people_ids()[mark.slot % w.history.people_ids().size()]
	var first: Dictionary = w.history.carvings_of(people)[0]
	var xp := w.hero_data.xp
	_examine(z, stone)
	var told := _history_secrets(w.hero_data)
	assert_array(Array(told)).contains_exactly(["history:%s:carving" % first["id"]])
	assert_str(str(w.hero_data.secrets[told[0]]["text"])).contains(str(first["carving"]))
	assert_int(w.hero_data.xp).is_equal(xp + Secret.XP)


## Review focus 3: reading the same people's carvings again tells the next untold event.
func test_reading_again_tells_the_next_untold_event_not_a_repeat() -> void:
	var w := _world("brockley")
	var z := w.active
	var stone := _carvings(z)[0]
	var people := w.history.people_ids()[(stone.get_part("HistoryMark") as HistoryMark).slot % 3]
	_examine(z, stone)
	_examine(z, stone)
	var notable := w.history.carvings_of(people)
	assert_array(Array(_history_secrets(w.hero_data))).contains_exactly_in_any_order(["history:%s:carving" % notable[0]["id"], "history:%s:carving" % notable[1]["id"]])


## Review focus 4: when a people has nothing left untold, a carving gives nothing and no XP.
func test_a_carving_with_nothing_untold_gives_nothing() -> void:
	var w := _world("brockley")
	var z := w.active
	var stone := _carvings(z)[0]
	var people := w.history.people_ids()[(stone.get_part("HistoryMark") as HistoryMark).slot % 3]
	for e: Dictionary in w.history.carvings_of(people):
		w.hero_data.secrets["history:%s:carving" % e["id"]] = {"text": "", "from": ""}
	var before := w.hero_data.secrets.size()
	var xp := w.hero_data.xp
	_examine(z, stone)
	assert_int(w.hero_data.secrets.size()).is_equal(before)
	assert_int(w.hero_data.xp).is_equal(xp)
	assert_bool(Lore.untold(z, stone)).is_false()


func _relic(z: Zone) -> Entity:
	for eid: String in z.entities:
		if (z.entities[eid] as Entity).has_part("Relic"):
			return z.entities[eid]
	return null


func test_the_relic_is_the_history_s_artifact_hidden_with_its_name_and_mods() -> void:
	var w := _world("east_light")
	var relic := _relic(w.active)
	assert_object(relic).is_not_null()
	var a: Dictionary = w.history.artifacts[w.history.relic()]
	assert_str(relic.blueprint).is_equal(str(db.history.artifacts[a["kind"]]["blueprint"]))
	assert_str((relic.get_part("Render") as Render).name).starts_with(str(a["name"]))
	assert_str((relic.get_part("Description") as Description).text).contains(str(a["material"]))
	assert_array(Array(Crafting.mods_of(relic))).contains_exactly(db.history.artifacts[a["kind"]]["mods"])
	assert_bool(w.active.is_hidden(relic)).is_true()
	assert_object(_relic(w.active)).is_same(relic)  # dressing twice adds nothing


func test_examining_the_relic_tells_the_chronicle_of_its_making() -> void:
	var w := _world("east_light")
	var relic := _relic(w.active)
	(relic.get_part("Hidden") as Hidden).found = true
	_examine(w.active, relic)
	var made := str(w.history.artifacts[w.history.relic()]["made"])
	assert_bool(w.hero_data.secrets.has("history:%s:chronicle" % made)).is_true()


## Review focus 5: the relic keeps its name and mods when carried to another zone and saved.
func test_the_relic_keeps_its_name_through_a_crossing_and_a_save() -> void:
	var w := _world("east_light")
	var relic := _relic(w.active)
	var name := (relic.get_part("Render") as Render).name
	(relic.get_part("Hidden") as Hidden).found = true
	var h := w.active.hero()
	h.pos = Zone.CARRIED
	h.pos = w.active.place_near(h, relic.pos)
	w.active.plan_all()
	w.active.act({"type": "pick_up", "item": relic.id})
	w.enter("church_bay", Vector2i(30, 6), w.active.now)
	var dir := "user://lore_test_save"
	assert_int(SaveStore.save_world(dir, w.hero_data, RngStreams.new(31), w)).is_equal(OK)
	var loaded := SaveStore.load_world(dir, db)
	var again: World = loaded["world"]
	var carried: Entity = again.active.entities.get(relic.id)
	assert_object(carried).is_not_null()
	assert_str((carried.get_part("Render") as Render).name).is_equal(name)
	assert_str(JSON.stringify(again.history.to_dict())).is_equal(JSON.stringify(w.history.to_dict()))


func test_a_save_from_before_histories_writes_one_from_its_seed() -> void:
	var w := _world("brockley", 31)
	var d := w.to_dict()
	d.erase("history")
	var again := World.from_dict(d, db, w.hero_data, 31)
	assert_str(JSON.stringify(again.history.to_dict())).is_equal(JSON.stringify(History.generate(db, 31).to_dict()))


## Task 6: someone who knows the old stories tells one in the salt rite, as Qud's water ritual
## gives sultan gospels.
func test_the_salt_rite_tells_an_old_story_for_rite_balance() -> void:
	var w := _world("church_bay")
	var z := w.active
	var npc: Entity = z.entities["cathal"]
	var talk := npc.get_part("Conversation") as Conversation
	assert_bool(talk.lore).is_true()
	var h := z.hero()
	h.pos = Zone.CARRIED
	h.pos = z.place_near(h, npc.pos)
	z.plan_all()
	Talk.open(w, "cathal")
	var view := Talk.choose(w, "base_rite")
	var ids := PackedStringArray()
	for c: Dictionary in view["choices"]:
		ids.append(str(c["id"]))
	assert_bool(ids.has("rite_lore")).is_true()
	var xp := w.hero_data.xp
	var balance := Rite.balance(w.hero_data, npc.id)
	Talk.choose(w, "rite_lore")
	assert_int(Rite.balance(w.hero_data, npc.id)).is_equal(balance - Rite.SECRET_COST)
	assert_int(_history_secrets(w.hero_data).size()).is_equal(1)
	assert_str(_history_secrets(w.hero_data)[0]).ends_with(":chronicle")
	assert_int(w.hero_data.xp).is_equal(xp + Secret.XP)


## Seen in the first captures: a stone told another people's boast. A carving speaks for the side
## that came out well (the defender of a held battle, otherwise the first named), and the end of
## the old world for anyone; each stone tells only its own people's.
func test_a_stone_tells_only_its_own_people_s_boasts_in_their_voice() -> void:
	var w := _world("brockley", 5)
	var z := w.active
	for stone in _carvings(z):
		var people := Lore.people_of(w.history, stone)
		var name := str(w.history.peoples[people]["name"])
		for i in 4:
			var before := _history_secrets(w.hero_data)
			_examine(z, stone)
			for sid in _history_secrets(w.hero_data):
				if before.has(sid):
					continue
				var e := w.history.event(sid.trim_prefix(Lore.PREFIX).split(":")[0])
				assert_array([people, ""]).contains([w.history.voice_of(e)])
				assert_str(str(w.hero_data.secrets[sid]["text"])).starts_with("Carved by the %s" % name)
