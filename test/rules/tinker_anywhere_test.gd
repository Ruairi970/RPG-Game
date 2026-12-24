extends GdUnitTestSuite
## Q7 rework: tinker anywhere, like Caves of Qud (Ruairi's card, 2026-12-24 00:23). No recipe needs
## a building beside you. The Wildcaller's kit knows arrows, the Artificer's the spear and the pick;
## a recipe you don't know stays unknown wherever you stand.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _zone(archetype: String) -> Zone:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN
	z.id = "test_tinker"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(["......", "......", "H....."]))
	z.hero_data = Hero.create(db, "h", "T", "electrician" if archetype == "artificer" else "butcher", "ordinary", PackedStringArray(), "coppervein", archetype)["hero"]
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	z.plan_all()
	return z


func test_a_wildcaller_makes_arrows_anywhere() -> void:
	var z := _zone("wildcaller")
	TestKit.hand(z, ["timber", "scrap_iron"])
	var before := Crafting.count(z, z.hero(), "arrow")
	assert_str(Crafting.craft(z, z.hero(), "arrows")).is_equal("")
	assert_int(Crafting.count(z, z.hero(), "arrow")).is_equal(before + 6)


func test_an_artificer_makes_a_spear_and_a_pick_anywhere() -> void:
	var z := _zone("artificer")
	TestKit.hand(z, ["timber", "timber", "scrap_iron", "scrap_iron", "scrap_iron"])
	assert_str(Crafting.craft(z, z.hero(), "spear")).is_equal("")
	assert_str(Crafting.craft(z, z.hero(), "pick")).is_equal("")


func test_a_recipe_you_dont_know_is_unknown() -> void:
	var z := _zone("breaker")
	TestKit.hand(z, ["timber", "scrap_iron"])
	assert_str(Crafting.craft(z, z.hero(), "arrows")).is_equal("unknown_recipe")
