extends GdUnitTestSuite
## Bones 2, Task 7: aetherium as a physical currency. Q5 Task 6: prices follow presence.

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


## Q5 Task 6: Qud's trade on our scale. Presence is Ethera plus standing bands; the multiplier is
## 0.20 + 0.04 x presence (5% to 95%); buying costs value / multiplier, selling pays value x it.
func test_prices_follow_presence_and_standing_bands() -> void:
	var w := _world(0)
	var z := w.active
	var siobhan: Entity = z.entities["siobhan"]
	var spear: Entity = z.entities["spear"]
	var buy := Trade.buy_price(z, siobhan, spear)
	assert_int(int(buy["price"])).is_equal(17)  # Ethera 4: x0.36, ceil(6 / 0.36)
	assert_str(str(buy["why"])).is_equal("Spear is worth 6; your presence is 4 (Ethera 4), so you pay 6 / 0.36.")
	var sell := Trade.sell_price(z, siobhan, spear)
	assert_int(int(sell["price"])).is_equal(2)  # floor(6 x 0.36)
	assert_str(str(sell["why"])).is_equal("Spear is worth 6; your presence is 4 (Ethera 4), so they pay 6 x 0.36.")
	# Her feeling for you no longer moves the price.
	(siobhan.get_part("Brain") as Brain).add_opinion(z.hero_id, 100, "you mended the boat", -1)
	assert_int(int(Trade.buy_price(z, siobhan, spear)["price"])).is_equal(17)
	# Standing bands with her faction: liked +1, loved +3.
	w.hero_data.change_reputation("islanders", 250, "you mended the boat")
	assert_int(int(Trade.buy_price(z, siobhan, spear)["price"])).is_equal(15)  # presence 5: x0.40
	w.hero_data.change_reputation("islanders", 350, "you saved the harbour")
	buy = Trade.buy_price(z, siobhan, spear)
	assert_int(int(buy["price"])).is_equal(13)  # presence 7: x0.48
	assert_str(str(buy["why"])).contains("(Ethera 4, loved by the Islanders +3)")
	# Disliked -1, hated -3.
	w.hero_data.change_reputation("islanders", -850, "you burned the boats")
	buy = Trade.buy_price(z, siobhan, spear)
	assert_int(int(buy["price"])).is_equal(19)  # presence 3: x0.32
	assert_str(str(buy["why"])).contains("disliked by the Islanders -1")
	w.hero_data.change_reputation("islanders", -400, "you killed the ferryman")
	assert_int(int(Trade.buy_price(z, siobhan, spear)["price"])).is_equal(25)  # presence 1: x0.24
	# The multiplier stays between 5% and 95%.
	w.hero_data.reputation.clear()
	w.hero_data.attrs["eth"] = 30
	assert_int(int(Trade.buy_price(z, siobhan, spear)["price"])).is_equal(7)  # x0.95
	assert_int(int(Trade.sell_price(z, siobhan, spear)["price"])).is_equal(5)
	w.hero_data.attrs["eth"] = 0
	w.hero_data.change_reputation("islanders", -600, "you burned the boats")
	assert_int(int(Trade.buy_price(z, siobhan, spear)["price"])).is_equal(75)  # presence -3: x0.08
	w.hero_data.attrs["eth"] = -5
	assert_int(int(Trade.buy_price(z, siobhan, spear)["price"])).is_equal(120)  # floor x0.05


## Merchants restock the goods they started with each dawn (06:00), never beyond that.
func test_merchant_restocks_at_dawn() -> void:
	var w := _world(20)
	var z := w.active
	var siobhan: Entity = z.entities["siobhan"]
	Trade.stock(z, siobhan, PackedStringArray(["sling_stone", "sling_stone"]))
	var stones := func() -> int:
		return Array(Trade.goods(z, siobhan)).filter(func(i: String) -> bool: return (z.entities[i] as Entity).blueprint == "sling_stone").size()
	assert_int(stones.call()).is_equal(2)
	var first: String = Array(Trade.goods(z, siobhan)).filter(func(i: String) -> bool: return (z.entities[i] as Entity).blueprint == "sling_stone")[0]
	assert_bool(Trade.buy(w, "siobhan", first)["ok"]).is_true()
	assert_int(stones.call()).is_equal(1)
	z.now = (5 * 60 + 59) * Zone.TICKS_PER_TURN  # 05:59, day 1
	assert_bool(z.act({"type": "wait"})["ok"]).is_true()
	assert_int(stones.call()).is_equal(1)
	z.now = (Zone.TURNS_PER_DAY + 6 * 60) * Zone.TICKS_PER_TURN  # 06:00, day 2
	assert_bool(z.act({"type": "wait"})["ok"]).is_true()
	assert_int(stones.call()).is_equal(2)
	assert_bool((siobhan.get_part("Inventory") as Inventory).items.has(first)).is_false()
	assert_bool((z.hero().get_part("Inventory") as Inventory).items.has(first)).is_true()
	# Once a dawn, and never beyond what she started with.
	assert_bool(z.act({"type": "wait"})["ok"]).is_true()
	assert_int(stones.call()).is_equal(2)
	# The stock list survives a save.
	var back := Zone.from_dict(JSON.parse_string(JSON.stringify(z.to_dict())), db)
	assert_int((back.entities["siobhan"].get_part("Merchant") as Merchant).stock.size()).is_equal(2)


## Feeling still decides whether they trade at all: not when hostile, and not when they hate you.
func test_hostile_or_hating_will_not_trade() -> void:
	var w := _world(20)
	var z := w.active
	var siobhan: Entity = z.entities["siobhan"]
	var brain := siobhan.get_part("Brain") as Brain
	brain.temperament = "peaceful"  # never attacks, so the talk stays open
	brain.add_opinion(z.hero_id, -60, "you robbed her", -1)
	var view := Talk.open(w, "siobhan")
	assert_bool(view["ok"]).is_true()
	var found := false
	for c: Dictionary in view["choices"]:
		if str(c["id"]) == "base_trade":
			found = true
			assert_bool(c["enabled"]).is_false()
			assert_str(str(c["why"])).is_equal("Siobhán won't deal with you.")
	assert_bool(found).is_true()
	assert_str(str(Trade.buy(w, "siobhan", "spear")["reason"])).is_equal("will_not_trade")
	z.give(z.hero(), db.blueprints.spawn("knife", "my_knife"))
	assert_str(str(Trade.sell(w, "siobhan", "my_knife")["reason"])).is_equal("will_not_trade")
	# Hostile: an ordinary islander who hates you would sooner fight.
	brain.temperament = "neutral"
	assert_bool(Factions.hostile(z, siobhan, z.hero())).is_true()
	assert_str(str(Trade.buy(w, "siobhan", "spear")["reason"])).is_equal("will_not_trade")
	# Mildly put out is not enough to stop her.
	brain.opinions.clear()
	brain.add_opinion(z.hero_id, -40, "you were rude", -1)
	assert_bool(Trade.buy(w, "siobhan", "spear")["ok"]).is_true()


func test_buying_moves_item_and_aetherium() -> void:
	var w := _world(20)
	var z := w.active
	var view := Talk.open(w, "siobhan")
	assert_bool(_ids(view).has("base_trade")).is_true()
	view = Talk.choose(w, "base_trade")
	assert_bool(_ids(view).has("buy:spear")).is_true()
	assert_str(str(view["text"])).contains("You have 20 aetherium.")
	view = Talk.choose(w, "buy:spear")
	assert_bool(view["ok"]).is_true()
	assert_bool((z.hero().get_part("Inventory") as Inventory).items.has("spear")).is_true()
	assert_int(Trade.aetherium(z, z.hero())).is_equal(3)
	assert_int(Trade.aetherium(z, z.entities["siobhan"])).is_equal(37)
	assert_int(z.deeds.of_type("bought").size()).is_equal(1)
	# Sell it back: she pays 6 x 0.36.
	assert_bool(Trade.sell(w, "siobhan", "spear")["ok"]).is_true()
	assert_int(Trade.aetherium(z, z.hero())).is_equal(5)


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
	assert_int(Trade.aetherium(z, z.hero())).is_equal(2)
	assert_int(Trade.aetherium(z, siobhan)).is_equal(30)
	var seen := {}
	for eid: String in z.entities:
		var inv := (z.entities[eid] as Entity).get_part("Inventory") as Inventory
		if inv == null:
			continue
		for item_id in inv.items:
			assert_bool(seen.has(item_id)).override_failure_message("%s held twice" % item_id).is_false()
			seen[item_id] = eid
