extends GdUnitTestSuite
## Q6 Task 10: materials, recipes and mods (Caves of Qud's tinkering, made deterministic).
## Take an item apart for its fixed yield of materials (a toolkit adds one of the first). Craft
## from a recipe you know: from your archetype's kit or taught in the salt rite. Mods: at most 3 on
## an item, each once; sharp (+1 PV, 1 scrap iron) on blades, axes and spears.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(origin := "butcher", archetype := "breaker") -> Hero:
	return Hero.create(db, "h", "T", origin, "ordinary", PackedStringArray(), "coppervein", archetype)["hero"] as Hero


func _zone(rows: Array, hero: Hero = null) -> Zone:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.hero_data = hero if hero != null else _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	z.plan_all()
	return z


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func test_take_apart_gives_fixed_yield() -> void:
	var z := _zone(["H..", "..."])
	var hatchet := TestKit.hand(z, ["hatchet"])[0]
	assert_str(Crafting.yield_words(z, hatchet)).is_equal("Takes apart into 1 scrap iron and 1 timber.")
	_ok(z, {"type": "take_apart", "item": hatchet})
	assert_bool(z.entities.has(hatchet)).is_false()
	assert_int(Crafting.count(z, z.hero(), "scrap_iron")).is_equal(1)
	assert_int(Crafting.count(z, z.hero(), "timber")).is_equal(1)
	# Materials stack.
	_ok(z, {"type": "take_apart", "item": TestKit.hand(z, ["knife"])[0]})
	assert_int(Crafting.count(z, z.hero(), "scrap_iron")).is_equal(2)
	var stacks := Array((z.hero().get_part("Inventory") as Inventory).items).filter(func(id: String) -> bool: return (z.entities[id] as Entity).blueprint == "scrap_iron")
	assert_int(stacks.size()).is_equal(1)
	# Things with no yield can't be taken apart.
	assert_str(str(z.act({"type": "take_apart", "item": TestKit.hand(z, ["rock"])[0]})["reason"])).is_equal("nothing_to_take")


func test_toolkit_adds_one() -> void:
	var z := _zone(["H..", "..."])
	TestKit.hand(z, ["toolkit"])
	var hatchet := TestKit.hand(z, ["hatchet"])[0]
	assert_str(Crafting.yield_words(z, hatchet)).is_equal("Takes apart into 2 scrap iron and 1 timber (the toolkit adds 1).")
	_ok(z, {"type": "take_apart", "item": hatchet})
	assert_int(Crafting.count(z, z.hero(), "scrap_iron")).is_equal(2)
	assert_int(Crafting.count(z, z.hero(), "timber")).is_equal(1)


func test_learn_torch_recipe_in_the_rite_and_craft_it() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 12 * 60)
	var z := w.active
	assert_bool(Crafting.knows(w.hero_data, db, "torch")).is_false()
	var cathal: Entity = z.entities["cathal"]
	z.hero().pos = cathal.pos + Vector2i(1, 0) if z.blocker(cathal.pos + Vector2i(1, 0)) == "" else cathal.pos + Vector2i(-1, 0)
	w.hero_data.rites[cathal.id] = {"balance": 50, "told": [], "shared": []}
	var node := Rite.view(w, cathal)
	var choice := (node["choices"] as Array).filter(func(c: Dictionary) -> bool: return str(c["id"]) == "rite_teach_recipe")
	assert_int(choice.size()).is_equal(1)
	assert_str(str(choice[0]["text"])).is_equal("Ask them to show you how to make a torch. (-50)")
	Rite.choose(w, cathal, "rite_teach_recipe")
	assert_bool(Crafting.knows(w.hero_data, db, "torch")).is_true()
	assert_int(Rite.balance(w.hero_data, cathal.id)).is_equal(0)
	# Craft one: a timber and a cloth.
	assert_str(str(z.act({"type": "craft", "recipe": "torch"})["reason"])).is_equal("missing_materials")
	TestKit.hand(z, ["timber", "cloth"])
	var torches_before := _count(z, "torch")
	_ok(z, {"type": "craft", "recipe": "torch"})
	assert_int(_count(z, "torch")).is_equal(torches_before + 1)
	assert_int(Crafting.count(z, z.hero(), "timber")).is_equal(0)
	# The recipe is kept in a save.
	var back := Hero.from_dict(JSON.parse_string(JSON.stringify(w.hero_data.to_dict())))
	assert_bool(Crafting.knows(back, db, "torch")).is_true()
	# An unknown recipe is refused; Artificers know the torch from the start.
	assert_str(str(z.act({"type": "craft", "recipe": "no_such"})["reason"])).is_equal("unknown_recipe")
	assert_bool(Crafting.knows(_hero("electrician", "artificer"), db, "torch")).is_true()


func test_sharp_mod_adds_pv_and_caps_at_three() -> void:
	var z := _zone(["H..", "..."])
	var hatchet := TestKit.hand(z, ["hatchet"])[0]
	var w := (z.entities[hatchet] as Entity).get_part("MeleeWeapon") as MeleeWeapon
	# A breaker doesn't know sharp, but a whetstone lets anyone apply it.
	assert_str(str(z.act({"type": "mod", "mod": "sharp", "item": hatchet})["reason"])).is_equal("unknown_recipe")
	TestKit.hand(z, ["whetstone"])
	assert_str(str(z.act({"type": "mod", "mod": "sharp", "item": hatchet})["reason"])).is_equal("missing_materials")
	TestKit.hand(z, ["scrap_iron", "scrap_iron"])
	var pv := w.pv
	_ok(z, {"type": "mod", "mod": "sharp", "item": hatchet})
	assert_int(w.pv).is_equal(pv + 1)
	assert_int(Crafting.count(z, z.hero(), "scrap_iron")).is_equal(1)
	assert_str(z.name_of(hatchet)).is_equal("Hatchet (sharp)")
	# Each mod once.
	assert_str(str(z.act({"type": "mod", "mod": "sharp", "item": hatchet})["reason"])).is_equal("already_modded")
	# Only fitting items: sharp goes on edges, not cudgels.
	var cudgel := TestKit.hand(z, ["cudgel"])[0]
	assert_str(str(z.act({"type": "mod", "mod": "sharp", "item": cudgel})["reason"])).is_equal("mod_does_not_fit")
	# At most three mods on an item.
	var mods := Crafting.mods_of(z.entities[hatchet])
	mods.append("test_a")
	mods.append("test_b")
	(z.entities[hatchet] as Entity).get_part("Mods").set("list", mods)
	var knife := TestKit.hand(z, ["knife"])[0]
	(z.entities[knife] as Entity).add_part(PartRegistry.create("Mods")).set("list", PackedStringArray(["a", "b", "c"]))
	assert_str(str(z.act({"type": "mod", "mod": "sharp", "item": knife})["reason"])).is_equal("too_many_mods")
	# Reinforced: +1 AV on armour, for a leather.
	var hero := _hero("electrician", "artificer")
	assert_bool(Crafting.knows(hero, db, "sharp")).is_true()
	var jacket := TestKit.hand(z, ["padded_jacket"])[0]
	z.hero_data.recipes.append("reinforced")
	TestKit.hand(z, ["leather"])
	var wear := (z.entities[jacket] as Entity).get_part("Wearable") as Wearable
	var av := wear.av
	_ok(z, {"type": "mod", "mod": "reinforced", "item": jacket})
	assert_int(wear.av).is_equal(av + 1)


func _count(z: Zone, blueprint: String) -> int:
	return Crafting.count(z, z.hero(), blueprint)
