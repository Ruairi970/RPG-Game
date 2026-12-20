extends GdUnitTestSuite
## Q5 gate: one scripted run through what Q5 added. Make a survivor with point-buy, shoot a
## rail hound with the sling, row to Church Bay, share the salt rite with Siobhán and buy her
## secret, which finds the hidden cache; take its hatchet and cleave the ram while it squares up
## to Cathal; shoot the nearly blind seal bull unaware (a crit); walk to Brockley and travel back by
## terrain time; and see Siobhán's stock come back at dawn.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _ok(result: Dictionary, what: String) -> void:
	assert_bool(bool(result["ok"])).override_failure_message("%s: %s" % [what, str(result.get("reason", ""))]).is_true()


func _place(w: World, at: Vector2i) -> void:
	var h := w.active.hero()
	h.pos = Zone.CARRIED
	h.pos = w.active.place_near(h, at)
	w.active.plan_all()


func _choice_starting(view: Dictionary, prefix: String) -> String:
	for c: Dictionary in view.get("choices", []):
		if str(c["id"]).begins_with(prefix):
			return str(c["id"])
	return ""


func _count(z: Zone, holder: Entity, blueprint: String) -> int:
	var n := 0
	for item_id in (holder.get_part("Inventory") as Inventory).items:
		if (z.entities[item_id] as Entity).blueprint == blueprint:
			n += 1
	return n


func test_q5_gate_run() -> void:
	# 1. Make a survivor in Qud's order, with point-buy.
	var draft := CreationDraft.new(db)
	assert_bool(draft.choose("origin", "butcher")).is_true()
	assert_bool(draft.choose("archetype", "breaker")).is_true()
	assert_bool(draft.lower("reg")).is_true()
	for key in ["dex", "dex", "eth", "eth", "str", "con"]:
		assert_bool(draft.raise(key)).override_failure_message(key).is_true()
	draft.name = "Gráinne"
	var made := draft.build()
	assert_bool(made["ok"]).override_failure_message(str(made["error"])).is_true()
	var hero: Hero = made["hero"]
	assert_int(int(hero.attrs["dex"]) + int(hero.attrs["eth"])).is_equal(12)
	var w := World.new_game(hero, db, Zones.START_ZONE, Zones.START_MINUTE)
	var harbour := w.active

	# 2. Shoot a rail hound with a sling (Q5 gave every survivor one; Q6 kits differ, so hand it over).
	TestKit.q5_kit(harbour)
	var h := harbour.hero()
	var sling := ""
	for item_id in (h.get_part("Inventory") as Inventory).items:
		if (harbour.entities[item_id] as Entity).blueprint == "sling":
			sling = item_id
	assert_str(sling).is_not_empty()
	_ok(harbour.act({"type": "wield", "item": sling}), "wield the sling")
	_ok(harbour.act({"type": "reload"}), "load the sling")
	var hound: Entity = harbour.entities["terminal_hound"]
	_place(w, hound.pos + Vector2i(-4, 0))
	var shot := harbour.fire_preview(hound.pos)
	assert_bool(shot["ok"]).override_failure_message(str(shot)).is_true()
	assert_str(str(shot["hit"])).is_equal("terminal_hound")
	assert_str(str(shot["crit"])).is_empty()  # it has seen you: no crit
	var hp_before := (hound.get_part("Anatomy") as Anatomy).body.part(str(shot["part"])).hp
	_ok(harbour.act({"type": "fire", "to": hound.pos}), "fire at the hound")
	assert_int(harbour.deeds.of_type("hero_shot").size()).is_equal(1)
	assert_int((hound.get_part("Anatomy") as Anatomy).body.part(str(shot["part"])).hp).is_less(hp_before)

	# 3. Row the Sound before the hounds close in.
	_place(w, harbour.entities["currach"].pos)
	_ok(w.act({"type": "row", "boat": "currach"}), "row")
	var bay := w.active
	assert_str(bay.id).is_equal("church_bay")

	# 4. The salt rite with Siobhán; her secret finds the hidden cache under the Boathouse floor.
	var siobhan: Entity = bay.entities["siobhan"]
	var cache: Entity = bay.entities["boathouse_cache"]
	assert_bool(bay.is_hidden(cache)).is_true()
	_place(w, siobhan.pos)
	_ok(Talk.open(w, "siobhan"), "talk to Siobhán")
	var rite := Talk.choose(w, "base_rite")
	assert_str(_choice_starting(rite, "rite_buy_secret")).is_not_empty()
	rite = Talk.choose(w, "rite_buy_secret")
	assert_bool(hero.secrets.has("boathouse_cache")).is_true()
	assert_bool(bay.is_hidden(cache)).is_false()
	Talk.choose(w, "base_back")
	Talk.choose(w, "base_bye")

	# 5. Take the hatchet from the cache and cleave the ram while it squares up to Cathal.
	_place(w, cache.pos + Vector2i(0, 1))
	_ok(bay.act({"type": "pick_up", "item": "boathouse_cache"}), "take the hatchet")
	_ok(bay.act({"type": "wield", "item": "boathouse_cache"}), "wield the hatchet")
	var ram: Entity = bay.entities["system_ram"]
	var cathal: Entity = bay.entities["cathal"]
	var side := Vector2i.ZERO
	for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		if (bay.grid.in_bounds(ram.pos + d) and not bay.grid.blocks_move(ram.pos + d)) and (bay.grid.in_bounds(ram.pos - d) and not bay.grid.blocks_move(ram.pos - d)) and bay.blocker(ram.pos + d) == "" and bay.blocker(ram.pos - d) == "":
			side = d
			break
	assert_object(side).is_not_equal(Vector2i.ZERO)
	cathal.pos = ram.pos + side
	bay.hero().pos = ram.pos - side
	bay.plan_all()
	var blow := Combat.preview(bay.hero(), ram, "leg_fl", 0, bay)
	assert_str(str(blow["crit"])).is_equal("unaware")  # it is set on Cathal, not you
	assert_str(str(blow["rider"])).is_equal("cleave")
	assert_str(Combat.explain(bay, bay.hero(), ram, "leg_fl")).contains("It would sever the")
	_ok(bay.act({"type": "strike", "target": "system_ram", "part": "leg_fl"}), "strike the ram's foreleg")
	assert_bool(bay.is_alive(ram)).is_true()
	var crit: Dictionary = bay.deeds.of_type("crit")[-1]
	assert_str(str(crit["rider"])).is_equal("cleave")
	assert_bool((ram.get_part("Anatomy") as Anatomy).body.severed.has("leg_fl")).is_true()  # the cleave takes the ruined leg
	assert_bool(bay.entities.has("system_ram_leg_fl")).is_true()

	# 6. East to the lighthouse: the nearly blind seal bull never sees the sling stone coming.
	h = bay.hero()
	var stone := ""
	for item_id in (h.get_part("Inventory") as Inventory).items:
		if (bay.entities[item_id] as Entity).blueprint == "sling_stone":
			stone = item_id
	assert_str(stone).is_not_empty()
	_ok(bay.act({"type": "wield", "item": sling}), "take up the sling again")
	_ok(bay.act({"type": "reload"}), "load the last stone")
	_place(w, Vector2i(bay.grid.width - 1, 6))
	_ok(w.act({"type": "step", "to": Vector2i(bay.grid.width, bay.hero().pos.y)}), "walk east")
	var light := w.active
	assert_str(light.id).is_equal("east_light")
	var bull: Entity = light.entities["seal_bull"]
	var spot := Vector2i(-1, -1)
	for dx in range(-5, 6):
		for dy in range(-5, 6):
			var p := bull.pos + Vector2i(dx, dy)
			if TileGrid.distance(p, bull.pos) == 5 and (light.grid.in_bounds(p) and not light.grid.blocks_move(p)) and light.blocker(p) == "" and light.grid.can_see(p, bull.pos) and spot == Vector2i(-1, -1):
				spot = p
	assert_object(spot).is_not_equal(Vector2i(-1, -1))
	light.hero().pos = spot
	light.plan_all()
	var sneak := light.fire_preview(bull.pos)
	assert_str(str(sneak["hit"])).is_equal("seal_bull")
	assert_str(str(sneak["crit"])).is_equal("unaware")
	_ok(light.act({"type": "fire", "to": bull.pos}), "shoot the seal bull")
	assert_int(light.deeds.of_type("crit").size()).is_equal(1)  # missiles record their crits too
	assert_str(str(light.deeds.of_type("crit")[0]["why"])).is_equal("unaware")
	_place(w, Vector2i(0, 1))
	_ok(w.act({"type": "step", "to": Vector2i(-1, light.hero().pos.y)}), "walk back west")
	assert_str(w.active.id).is_equal("church_bay")
	bay = w.active

	# 7. Walk west to Brockley, then travel back on the map: Church Bay is grass, 30 turns.
	_place(w, Vector2i(0, 1))
	_ok(w.act({"type": "step", "to": Vector2i(-1, bay.hero().pos.y)}), "walk west")
	assert_str(w.active.id).is_equal("brockley")
	w.active.entities["stone_warden"].pos = Vector2i(13, 19)  # out on the scree, out of sight
	w.active.plan_all()
	var option: Dictionary = {}
	for o: Dictionary in w.travel_options():
		if str(o["zone"]) == "church_bay":
			option = o
	assert_int(int(option["turns"])).is_equal(30)
	assert_str(str(option["why"])).is_equal("grass 30 at Church Bay")
	var before := int(w.active.next_at[w.active.hero_id])
	_ok(w.travel("church_bay"), "travel to Church Bay")
	assert_str(w.active.id).is_equal("church_bay")
	assert_int(int(w.active.next_at[w.active.hero_id]) - before).is_greater_equal(30 * Zone.TICKS_PER_TURN)

	# 8. Buy a sling stone from Siobhán; after the next dawn she has it again.
	bay = w.active
	siobhan = bay.entities["siobhan"]
	var stones := _count(bay, siobhan, "sling_stone")
	_place(w, siobhan.pos)
	_ok(Talk.open(w, "siobhan"), "talk to Siobhán again")
	var trade := Talk.choose(w, "base_trade")
	var buy := _choice_starting(trade, "buy:sling_stone")
	assert_str(buy).is_not_empty()
	Talk.choose(w, buy)
	assert_int(_count(bay, siobhan, "sling_stone")).is_equal(stones - 1)
	Talk.choose(w, "base_back")
	Talk.choose(w, "base_bye")
	_place(w, Vector2i(0, 1))
	_ok(w.act({"type": "step", "to": Vector2i(-1, bay.hero().pos.y)}), "walk west again")
	w.active.entities["stone_warden"].pos = Vector2i(13, 19)
	w.active.plan_all()
	var next_dawn := (Zone.TURNS_PER_DAY + Trade.DAWN_MINUTE) * Zone.TICKS_PER_TURN
	while w.active.now < next_dawn:
		_ok(w.active.act({"type": "wait"}), "wait for dawn")
	_ok(w.travel("church_bay"), "travel back at dawn")
	assert_int(_count(w.active, w.active.entities["siobhan"], "sling_stone")).is_equal(stones)
