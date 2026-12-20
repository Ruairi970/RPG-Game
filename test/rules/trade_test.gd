extends GdUnitTestSuite
## Bones 2, Task 7: aetherium as a physical currency, and prices that follow feeling.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


## The hero beside Siobhán, who sells a spear; the hero carries `purse` aetherium.
func _world(purse: int) -> World:
	var w := World.new()
	w.db = db
	w.hero_data = _hero()
	var z := Zone.new()
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(["Hs.."]))
	z.hero_data = w.hero_data
	z.add(Zone.hero_entity(w.hero_data, db), Vector2i(0, 0), true)
	var siobhan := db.blueprints.spawn("islander", "siobhan")
	(siobhan.get_part("Render") as Render).name = "Siobhán"
	z.add(siobhan, Vector2i(1, 0))
	z.give(siobhan, db.blueprints.spawn("spear", "spear"))
	Trade.add_aetherium(z, siobhan, 20)
	if purse > 0:
		Trade.add_aetherium(z, z.hero(), purse)
	z.plan_all()
	w.active = z
	return w


func _ids(view: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for c: Dictionary in view.get("choices", []):
		out.append(str(c["id"]))
	return out


func test_prices_follow_feeling_and_explain_why() -> void:
	var w := _world(0)
	var z := w.active
	var siobhan: Entity = z.entities["siobhan"]
	var spear: Entity = z.entities["spear"]
	var buy := Trade.buy_price(z, siobhan, spear)
	assert_int(int(buy["price"])).is_equal(9)  # value 6 at feeling 0: x1.5
	assert_str(str(buy["why"])).is_equal("Spear is worth 6; Siobhán is wary of you (0), so x1.5.")
	assert_int(int(Trade.sell_price(z, siobhan, spear)["price"])).is_equal(3)
	(siobhan.get_part("Brain") as Brain).add_opinion(z.hero_id, 100, "you mended the boat", -1)
	assert_int(int(Trade.buy_price(z, siobhan, spear)["price"])).is_equal(6)
	assert_int(int(Trade.sell_price(z, siobhan, spear)["price"])).is_equal(6)
	(siobhan.get_part("Brain") as Brain).opinions.clear()
	(siobhan.get_part("Brain") as Brain).add_opinion(z.hero_id, -40, "you were rude", -1)
	assert_int(int(Trade.buy_price(z, siobhan, spear)["price"])).is_equal(11)  # ceil(6 x 1.7)


func test_buying_moves_item_and_aetherium() -> void:
	var w := _world(12)
	var z := w.active
	var view := Talk.open(w, "siobhan")
	assert_bool(_ids(view).has("base_trade")).is_true()
	view = Talk.choose(w, "base_trade")
	assert_bool(_ids(view).has("buy:spear")).is_true()
	assert_str(str(view["text"])).contains("You have 12 aetherium.")
	view = Talk.choose(w, "buy:spear")
	assert_bool(view["ok"]).is_true()
	assert_bool((z.hero().get_part("Inventory") as Inventory).items.has("spear")).is_true()
	assert_int(Trade.aetherium(z, z.hero())).is_equal(3)
	assert_int(Trade.aetherium(z, z.entities["siobhan"])).is_equal(29)
	assert_int(z.deeds.of_type("bought").size()).is_equal(1)
	# Sell it back: she pays half its worth at this feeling.
	assert_bool(Trade.sell(w, "siobhan", "spear")["ok"]).is_true()
	assert_int(Trade.aetherium(z, z.hero())).is_equal(6)


func test_trade_refusals_and_unwield_on_give() -> void:
	var w := _world(4)
	var z := w.active
	var result := Trade.buy(w, "siobhan", "spear")
	assert_bool(result["ok"]).is_false()
	assert_str(str(result["reason"])).is_equal("not_enough_aetherium")
	Talk.open(w, "siobhan")
	var view := Talk.choose(w, "base_trade")
	for c: Dictionary in view["choices"]:
		if str(c["id"]) == "buy:spear":
			assert_bool(c["enabled"]).is_false()
			assert_str(str(c["why"])).is_equal("You have 4 aetherium.")
	# Give away the spear you hold: it is unwielded first.
	var mine := db.blueprints.spawn("spear", "my_spear")
	z.give(z.hero(), mine)
	assert_bool(z.act({"type": "wield", "item": "my_spear"})["ok"]).is_true()
	assert_bool(Talk.give(w, z.entities["siobhan"], "my_spear")).is_true()
	assert_str((z.hero().get_part("Inventory") as Inventory).wielded).is_equal("")
	assert_str(str(Combat.weapon(z.hero(), z)["name"])).is_equal("Fists")
	assert_bool(Trade.buy(w, "siobhan", "nothing")["ok"]).is_false()


func test_aetherium_merges_into_one_stack() -> void:
	var w := _world(5)
	var z := w.active
	Trade.add_aetherium(z, z.hero(), 7)
	var stacks := Array((z.hero().get_part("Inventory") as Inventory).items).filter(func(i: String) -> bool: return (z.entities[i] as Entity).blueprint == "aetherium")
	assert_int(stacks.size()).is_equal(1)
	assert_int(Trade.aetherium(z, z.hero())).is_equal(12)
	var loose := db.blueprints.spawn("aetherium", "found_pouch")
	(loose.get_part("Stack") as Stack).count = 3
	z.give(z.hero(), loose)
	assert_int(Trade.aetherium(z, z.hero())).is_equal(15)
	assert_bool(z.entities.has("found_pouch")).is_false()


## Review fix I1: giving your aetherium merges it into theirs, and no item ends up in two hands.
func test_giving_aetherium_merges_and_never_shares_an_item() -> void:
	var w := _world(12)
	var z := w.active
	var siobhan: Entity = z.entities["siobhan"]
	var pouch := ""
	for item_id in (z.hero().get_part("Inventory") as Inventory).items:
		if (z.entities[item_id] as Entity).blueprint == Trade.CURRENCY:
			pouch = item_id
	assert_bool(Talk.give(w, siobhan, pouch)).is_true()
	assert_int(Trade.aetherium(z, siobhan)).is_equal(32)
	assert_int(Trade.aetherium(z, z.hero())).is_equal(0)
	assert_str((siobhan.get_part("Inventory") as Inventory).wielded).is_equal("")  # coin doesn't arm her
	z.give(z.hero(), db.blueprints.spawn("spear", "spear_2"))
	Talk.open(w, "siobhan")
	Talk.choose(w, "base_trade")
	var sold := Talk.choose(w, "sell:spear_2")
	assert_bool(sold["ok"]).override_failure_message(str(sold)).is_true()
	assert_int(Trade.aetherium(z, z.hero())).is_equal(3)
	assert_int(Trade.aetherium(z, siobhan)).is_equal(29)
	var seen := {}
	for eid: String in z.entities:
		var inv := (z.entities[eid] as Entity).get_part("Inventory") as Inventory
		if inv == null:
			continue
		for item_id in inv.items:
			assert_bool(seen.has(item_id)).override_failure_message("%s held twice" % item_id).is_false()
			seen[item_id] = eid
