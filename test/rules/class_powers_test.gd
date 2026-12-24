extends GdUnitTestSuite
## Q8.1 task 4 (docs/plans/q8-classes.md): each class's grid action and passive, alone and meeting
## one existing system.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


## A hero of `archetype` at the gate who has taken `class_id`.
func _classed(archetype: String, class_id: String) -> Hero:
	var origin := "butcher" if archetype == "breaker" else "electrician"
	var hero: Hero = Hero.create(db, "h", "T", origin, "ordinary", PackedStringArray(), "coppervein", archetype)["hero"]
	match class_id:
		"stormcaller":
			hero.note("power_kill", "power_kill|a", {"target_kind": "system_ram"})
			hero.note("power_kill", "power_kill|b", {"target_kind": "rail_hound"})
		"wake_duelist":
			hero.note("spoiled", "spoiled|a", {"target": "a"})
			hero.note("spoiled", "spoiled|b", {"target": "b"})
		"glasswright":
			hero.note("crafted", "crafted|torch", {"target": "torch"})
			hero.note("crafted", "crafted|arrows", {"target": "arrows"})
			hero.note("modded", "modded|sharp|knife", {"target": "sharp"})
	hero.gain_xp(4 * Hero.XP_PER_LEVEL, db)
	var why := hero.choose_class(db, class_id) if class_id != "" else ""
	assert_str(why).override_failure_message("%s: %s" % [class_id, why]).is_empty()
	return hero


## Hero at H; creatures of `blueprint` at each r (ids foe0, foe1, ...).
func _arena(rows: Array, hero: Hero, blueprint := "system_ram", minute := 12 * 60) -> Zone:
	var z := Zone.new()
	z.id = "arena"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.now = minute * Zone.TICKS_PER_TURN
	z.add(Zone.hero_entity(hero, db), z.grid.markers["H"][0], true)
	z.attach_hero(hero)
	var i := 0
	for at: Vector2i in z.grid.markers.get("r", []):
		z.add(db.blueprints.spawn(blueprint, "foe%d" % i), at)
		i += 1
	return z


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func _powers(z: Zone) -> SystemPowers:
	return z.hero().get_part("SystemPowers") as SystemPowers


func _torso(e: Entity) -> BodyPart:
	return (e.get_part("Anatomy") as Anatomy).body.part("torso")


func test_every_offered_class_action_is_one_the_grid_knows() -> void:
	for cid: String in db.classes:
		var def: ClassDef = db.classes[cid]
		if def.offered:
			for a in def.actions:
				assert_bool(ClassPowers.COSTS.has(a)).override_failure_message(a).is_true()


func test_root_holds_a_creature_s_shown_action_back_once() -> void:
	var z := _arena(["H...r"], _classed("wildcaller", "rootbinder"))
	z.plan_all()
	var foe: Entity = z.entities["foe0"]
	var kind := str(z.intent_of("foe0").get("kind", ""))
	var due: int = z.next_at["foe0"]
	var energy := _powers(z).energy
	_ok(z, {"type": "root", "target": "foe0"})
	assert_int(int(z.next_at["foe0"])).is_greater_equal(due + z.delay(foe, Zone.ACTION_COST))
	assert_str(str(z.intent_of("foe0").get("kind", ""))).is_equal(kind)
	assert_int(_powers(z).energy).is_equal(mini(_powers(z).max_energy, energy - 5 + _powers(z).restored))
	assert_str(str(z.act({"type": "root", "target": "foe0"})["reason"])).is_equal("rooted_recently")
	assert_bool(z.deeds.of_type("rooted").is_empty()).is_false()


func test_root_needs_sight() -> void:
	var z := _arena(["H.#.r"], _classed("wildcaller", "rootbinder"))
	assert_str(str(z.act({"type": "root", "target": "foe0"})["reason"])).is_equal("not_in_sight")


func test_a_rootbinder_s_mark_reaches_two_tiles_further() -> void:
	var rows := ["H.......r"]  # eight tiles away
	var plain := _arena(rows, _classed("wildcaller", ""))
	assert_str(str(plain.act({"type": "mark", "target": "foe0"})["reason"])).is_equal("not_in_sight")
	var binder := _arena(rows, _classed("wildcaller", "rootbinder"))
	_ok(binder, {"type": "mark", "target": "foe0"})


func test_detonate_bursts_a_mark_and_splashes_whoever_stands_beside_it() -> void:
	var z := _arena(["H...r", "....r"], _classed("wildcaller", "stormcaller"))
	for foe in ["foe0", "foe1"]:
		(z.entities[foe].get_part("Speed") as Speed).quickness = 1  # they stand still for the test
	assert_str(str(z.act({"type": "detonate", "target": "foe0"})["reason"])).is_equal("no_mark")
	_ok(z, {"type": "mark", "target": "foe0"})
	var hp0 := _torso(z.entities["foe0"]).hp
	var hp1 := _torso(z.entities["foe1"]).hp
	_ok(z, {"type": "detonate", "target": "foe0"})
	assert_int(_torso(z.entities["foe0"]).hp).is_equal(hp0 - 3)
	assert_int(_torso(z.entities["foe1"]).hp).is_equal(hp1 - 1)
	assert_bool(_powers(z).marks.has("foe0")).is_false()


func test_a_kill_by_detonate_counts_as_a_power_kill() -> void:
	var hero := _classed("wildcaller", "stormcaller")
	var z := _arena(["H...r"], hero)
	_ok(z, {"type": "mark", "target": "foe0"})
	_torso(z.entities["foe0"]).hp = 2
	_ok(z, {"type": "detonate", "target": "foe0"})
	assert_str(str(z.deeds.of_type("killed")[0]["means"])).is_equal("power:detonate")


func test_counter_strikes_back_with_all_that_hold_stopped() -> void:
	var hero := _classed("breaker", "chain_guard")
	var z := _arena(["Hr"], hero)
	var p := _powers(z)
	assert_int(p.hold_value).is_equal(int(hero.derived(db)["hold"]) + 1)
	z.plan_all()
	_ok(z, {"type": "hold"})
	_ok(z, {"type": "hold"})  # the ram's blow lands into the hold
	assert_int(p.stored).is_greater(0)
	var stored := p.stored
	_torso(z.entities["foe0"]).max_hp = 30  # room for the whole blow to show
	_torso(z.entities["foe0"]).hp = 30
	var before := _torso(z.entities["foe0"]).hp
	var plain := int(Combat.preview(z.hero(), z.entities["foe0"], "torso", 0, z)["damage"])
	_ok(z, {"type": "counter", "target": "foe0"})
	assert_int(before - _torso(z.entities["foe0"]).hp).is_equal(plain + stored)
	assert_int(p.stored).is_equal(0)


func test_flurry_needs_an_exposed_creature_and_strikes_twice() -> void:
	var z := _arena(["Hr"], _classed("breaker", "wake_duelist"))
	(z.entities["foe0"].get_part("Brain") as Brain).temperament = "docile"
	(z.entities["foe0"].get_part("Brain") as Brain).clear_goals()
	(z.entities["foe0"].get_part("Anatomy") as Anatomy).body.part("torso").max_hp = 30
	_torso(z.entities["foe0"]).hp = 30
	# A docile ram is not hunting the hero: unaware, so exposed.
	_ok(z, {"type": "flurry", "target": "foe0"})
	assert_int(z.deeds.of_type("hero_struck").size()).is_equal(2)
	# An aggressive ram that hunts the hero, squared up alone, is not exposed.
	var hunted := _arena(["Hr"], _classed("breaker", "wake_duelist"))
	hunted.plan_all()
	_ok(hunted, {"type": "wait"})
	assert_bool(ClassPowers.exposed(hunted, hunted.hero(), hunted.entities["foe0"])).is_false()
	var why := str(hunted.act({"type": "flurry", "target": "foe0"})["reason"])
	assert_str(why).is_equal("not_exposed")


func test_a_duelist_pierces_deeper_into_an_exposed_creature() -> void:
	var duelist := _arena(["Hr"], _classed("breaker", "wake_duelist"))
	var plain := _arena(["Hr"], _classed("breaker", ""))
	for z: Zone in [duelist, plain]:
		(z.entities["foe0"].get_part("Brain") as Brain).temperament = "docile"
		(z.entities["foe0"].get_part("Brain") as Brain).clear_goals()
	assert_bool(ClassPowers.exposed(duelist, duelist.hero(), duelist.entities["foe0"])).is_true()
	var a := int(Combat.preview(duelist.hero(), duelist.entities["foe0"], "head", 0, duelist)["pv"])
	var b := int(Combat.preview(plain.hero(), plain.entities["foe0"], "head", 0, plain)["pv"])
	assert_int(a).is_equal(b + 1)


func test_a_lamp_lights_burns_a_hostile_and_mends_the_hero_in_turn() -> void:
	var hero := _classed("artificer", "lampwright")
	var z := _arena(["....", "H..r", "...."], hero, "system_ram", 23 * 60)
	(z.entities["foe0"].get_part("Speed") as Speed).quickness = 1  # it stays where it is
	hero.body.take_damage("torso", 2)
	_ok(z, {"type": "lamp"})
	var lamps := z.entities.values().filter(func(e: Entity) -> bool: return e.has_part("Lamp"))
	assert_int(lamps.size()).is_equal(1)
	var lamp: Entity = lamps[0]
	assert_bool(TileGrid.is_adjacent(lamp.pos, z.hero().pos)).is_true()
	assert_bool(Light.is_lit(z, lamp.pos + Vector2i(0, 0))).is_true()
	var foe_hp := _torso(z.entities["foe0"]).hp
	var hero_hp := hero.body.part("torso").hp
	for i in 11:
		_ok(z, {"type": "wait"})
	assert_int(_torso(z.entities["foe0"]).hp).is_less(foe_hp)
	assert_int(hero.body.part("torso").hp).is_greater(hero_hp)
	_ok(z, {"type": "lamp"})
	assert_int(z.entities.values().filter(func(e: Entity) -> bool: return e.has_part("Lamp")).size()).is_equal(1)


func test_burning_glass_sets_oil_alight_in_daylight_but_not_in_the_dark() -> void:
	var noon := _arena(["H...."], _classed("artificer", "glasswright"))
	Liquids.pour(noon, Vector2i(3, 0), "lamp_oil", 20)
	_ok(noon, {"type": "burning_glass", "to": Vector2i(3, 0)})
	assert_bool(Fire.burning(noon, Vector2i(3, 0))).is_true()
	var night := _arena(["H...."], _classed("artificer", "glasswright"), "system_ram", 2 * 60)
	Liquids.pour(night, Vector2i(3, 0), "lamp_oil", 20)
	assert_str(str(night.act({"type": "burning_glass", "to": Vector2i(3, 0)})["reason"])).is_equal("no_light")


func test_class_powers_survive_a_save() -> void:
	var z := _arena(["Hr"], _classed("breaker", "chain_guard"))
	_powers(z).stored = 3
	_powers(z).waits["foe0"] = 99
	var copy := PartRegistry.create("SystemPowers") as SystemPowers
	copy.load_dict(JSON.parse_string(JSON.stringify(_powers(z).to_dict())))
	assert_int(copy.stored).is_equal(3)
	assert_int(int(copy.waits["foe0"])).is_equal(99)


## Review finding 1: setting a lamp replanned every creature, so no shown blow ever landed.
func test_setting_a_lamp_does_not_stop_a_shown_blow() -> void:
	var hero := _classed("artificer", "lampwright")
	var z := _arena(["....", ".Hr.", "...."], hero)
	z.plan_all()
	_ok(z, {"type": "wait"})  # the ram shows its blow
	assert_bool(bool(z.intent_of("foe0").get("ready", false))).is_true()
	var hp := 0
	for part_id: String in hero.body.parts:
		hp += (hero.body.parts[part_id] as BodyPart).hp
	_ok(z, {"type": "lamp"})
	var after := 0
	for part_id: String in hero.body.parts:
		after += (hero.body.parts[part_id] as BodyPart).hp
	assert_int(z.deeds.of_type("enemy_struck").size()).is_greater(0)


## Review finding 3: the Counter store grew without limit while Hold took everything.
func test_the_counter_store_is_capped_at_twice_the_hold() -> void:
	var z := _arena(["Hr"], _classed("breaker", "chain_guard"))
	var p := _powers(z)
	for i in 10:
		p.hold = p.hold_value
		p.absorb(p.hold_value)
	assert_int(p.stored).is_equal(2 * p.hold_value)


## Review finding 4: levels after the class did not raise energy.
func test_a_level_up_refreshes_the_hero_s_energy_on_the_map() -> void:
	var hero := _classed("wildcaller", "rootbinder")
	var z := _arena(["H...."], hero)
	var before := _powers(z).max_energy
	hero.gain_xp(3 * Hero.XP_PER_LEVEL, db)
	_ok(z, {"type": "wait"})
	assert_int(_powers(z).max_energy).is_equal(int(hero.derived(db)["max_energy"]))
	assert_int(_powers(z).max_energy).is_greater(before)


## Review finding 5: Detonate's splash hurt the hero standing beside the target.
func test_detonate_spares_the_hero_beside_the_target() -> void:
	var hero := _classed("wildcaller", "stormcaller")
	var z := _arena(["Hr"], hero)
	(z.entities["foe0"].get_part("Speed") as Speed).quickness = 1
	_ok(z, {"type": "mark", "target": "foe0"})
	var hp := hero.body.part("torso").hp
	_ok(z, {"type": "detonate", "target": "foe0"})
	assert_int(hero.body.part("torso").hp).is_equal(hp)
	assert_array(ClassPowers.splash(z, z.hero(), z.entities["foe0"])).is_empty()


## Review finding 6 and play-through 1: a Marked creature finished by a blow or an arrow is a kill
## by the System's power: the Mark's bonus landed it.
func test_a_marked_kill_by_a_blow_is_a_power_kill() -> void:
	var z := _arena(["Hr"], _classed("wildcaller", ""))
	(z.entities["foe0"].get_part("Speed") as Speed).quickness = 1
	_ok(z, {"type": "mark", "target": "foe0"})
	_torso(z.entities["foe0"]).hp = 2
	_ok(z, {"type": "strike", "target": "foe0", "part": "torso"})
	assert_str(str(z.deeds.of_type("killed")[0]["means"])).is_equal("power:mark")
