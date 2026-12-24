extends GdUnitTestSuite
## Q5 Task 9: thin hooks for Q6 (equipment slots, materials, hostiles following you) and
## loading a Q4 save. Q6 Task 11: the reserved events now fire, and a Q5 save loads.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


## Qud's body parts each carry equipment slots; a severed part takes its slots with it.
func test_body_parts_declare_slots() -> void:
	var body := Body.humanoid()
	assert_array(Array(body.slots_of("head"))).contains_exactly(["head", "face"])
	assert_array(Array(body.slots_of("torso"))).contains_exactly(["body", "back"])
	assert_array(Array(body.slots_of("arm_r"))).contains_exactly(["arm_r", "hand_r"])
	assert_array(Array(body.slots_of("leg_l"))).contains_exactly(["feet"])
	var all: PackedStringArray = body.slots()
	for slot in ["head", "face", "body", "back", "arm_l", "hand_l", "arm_r", "hand_r", "feet"]:
		assert_bool(all.has(slot)).override_failure_message(slot).is_true()
	assert_int(all.size()).is_equal(9)  # both legs share the feet slot
	body.sever("arm_r")
	assert_bool(body.slots().has("hand_r")).is_false()
	assert_bool(body.slots().has("feet")).is_true()
	var hound := Body.from_shape("quadruped", {})
	assert_bool(hound.slots().has("hand_r")).is_false()
	assert_bool(hound.slots().has("body")).is_true()
	# Worn things: a slot -> item id map that exists, saves, and is empty for now.
	var inv := PartRegistry.create("Inventory") as Inventory
	assert_dict(inv.worn).is_empty()
	inv.worn["head"] = "cap"
	var back := PartRegistry.create("Inventory") as Inventory
	back.load_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	assert_str(str(back.worn.get("head", ""))).is_equal("cap")


## A part that wants turn_tick hears one event for each turn boundary the zone passes,
## with how many turns went by.
func test_turn_tick_reaches_parts_that_want_it() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 8 * 60)
	var z := w.active
	var listener := TickListener.new()
	listener.type = "TickListener"
	z.hero().add_part(listener)
	assert_int(listener.heard.size()).is_equal(0)
	assert_bool(z.act({"type": "wait"})["ok"]).is_true()
	assert_int(listener.heard.size()).is_greater(0)
	var turns := 0
	for t: int in listener.heard:
		turns += t
	assert_int(turns).is_equal(1)  # one wait is one turn


## Who crosses an edge with you is decided in one place; today it is your followers.
func test_companions_for_crossing_is_followers_today() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 8 * 60)
	var cathal: Entity = w.active.entities["cathal"]
	assert_array(Array(w.companions_for_crossing())).is_empty()
	(cathal.get_part("Brain") as Brain).push_goal({"kind": "follow", "leader": w.active.hero_id})
	cathal.pos = w.active.place_near(cathal, w.active.hero().pos)
	assert_array(Array(w.companions_for_crossing())).contains_exactly(["cathal"])
	assert_array(Array(w.companions_for_crossing())).is_equal(Array(w.followers_near()))


## A save folder written by the Q4 build (test/fixtures/q4_save: rowed to Church Bay, three
## waits) loads into Q5 and plays on.
func test_q4_save_loads_into_q5() -> void:
	var loaded := SaveStore.load_world("res://test/fixtures/q4_save", db)
	assert_bool(loaded["ok"]).override_failure_message(str(loaded.get("error", ""))).is_true()
	var w: World = loaded["world"]
	assert_str(w.active.id).is_equal("church_bay")
	assert_bool(w.frozen.has("ballycastle_harbour")).is_true()
	var z := w.active
	assert_bool(z.act({"type": "wait"})["ok"]).is_true()
	assert_bool(z.act({"type": "search"})["ok"]).is_true()
	# Q4 people gain Q5 behaviour: Siobhán still trades at Q5 prices; the hero's new fields are empty.
	var siobhan: Entity = z.entities["siobhan"]
	assert_bool(Trade.will_trade(z, siobhan)).is_true()
	assert_int(int(Trade.presence(z, siobhan)["presence"])).is_equal(4)
	assert_dict(w.hero_data.rites).is_empty()
	assert_dict(w.hero_data.secrets).is_empty()
	assert_dict((z.hero().get_part("Inventory") as Inventory).worn).is_empty()
	# Back across the Sound: the frozen Q4 harbour thaws and catches up.
	var boat: Entity = z.entities["currach"]
	z.hero().pos = z.place_near(z.hero(), boat.pos)
	z.plan_all()
	assert_bool(w.act({"type": "row", "boat": "currach"})["ok"]).is_true()
	assert_str(w.active.id).is_equal("ballycastle_harbour")
	assert_bool(w.active.act({"type": "wait"})["ok"]).is_true()
	# And it saves again as a Q5 save.
	var dir := "user://q4_into_q5_save"
	assert_int(SaveStore.save_world(dir, w.hero_data, loaded["rng"], w)).is_equal(OK)
	assert_bool(SaveStore.load_world(dir, db)["ok"]).is_true()


## Q6: the four events Q5 reserved now fire. Stepping into a puddle fires entered_cell then
## coated; heat fires heat_applied (a part may veto it); a bolt fires discharged on each it hits.
func test_reserved_events_now_fire() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 12 * 60)
	var z := w.active
	var h := z.hero()
	var ear := EventListener.new()
	ear.type = "EventListener"
	h.add_part(ear)
	var sea := Vector2i(-1, -1)
	for d in TileGrid.NEIGHBOURS:
		if sea.x < 0 and z.grid.can_step(h.pos, h.pos + d) and z.blocker(h.pos + d) == "":
			sea = h.pos + d
	Liquids.pour(z, sea, "water", 30)  # a puddle of rain
	z.plan_all()
	var stepped := z.act({"type": "step", "to": sea})
	assert_bool(stepped["ok"]).override_failure_message("%s %s -> %s" % [stepped["reason"], h.pos, sea]).is_true()
	assert_array(ear.heard.slice(0, 2)).is_equal([&"entered_cell", &"coated"])
	ear.heard.clear()
	Fire.heat(z, h, 100, "")
	assert_array(ear.heard).contains([&"heat_applied"])
	ear.veto_heat = true
	var before := Fire.temperature(h).temperature
	Fire.heat(z, h, 100, "")
	assert_int(Fire.temperature(h).temperature).is_equal(before)
	ear.heard.clear()
	var glass := TestKit.hand(z, ["storm_glass"])[0]
	assert_bool(z.act({"type": "discharge", "item": glass, "to": sea})["ok"]).is_true()
	assert_array(ear.heard).contains([&"discharged"])


## A save folder written by the Q5 build (test/fixtures/q5_save: rowed to Church Bay with the Q5
## kit, the sling wielded, three waits) loads into Q6: nothing worn, no pools, no heat; the old kit
## is kept, and the Q6 systems work on it.
func test_q5_save_loads_into_q6() -> void:
	var loaded := SaveStore.load_world("res://test/fixtures/q5_save", db)
	assert_bool(loaded["ok"]).override_failure_message(str(loaded.get("error", ""))).is_true()
	var w: World = loaded["world"]
	var z := w.active
	assert_str(z.id).is_equal("church_bay")
	var h := z.hero()
	var inv := h.get_part("Inventory") as Inventory
	assert_dict(inv.worn).is_empty()
	assert_str((z.entities[inv.wielded] as Entity).blueprint).is_equal("sling")
	assert_bool(z.pools.is_empty()).is_true()
	assert_bool(z.heat.is_empty()).is_true()
	assert_bool(h.has_part("Temperature")).is_false()
	assert_array(Array(w.hero_data.recipes)).is_empty()
	assert_bool(Stealth.sneaking(h)).is_false()
	# Q6 rules work on the Q5 world.
	assert_bool(z.act({"type": "wait"})["ok"]).is_true()
	assert_bool(z.act({"type": "sneak"})["ok"]).is_true()
	var flask := TestKit.hand(z, ["lamp_oil_flask"])[0]
	assert_bool(z.act({"type": "pour", "item": flask, "to": h.pos})["ok"]).is_true()
	assert_bool(Liquids.is_flammable(z, h.pos)).is_true()
	var dir := "user://q5_into_q6_save"
	assert_int(SaveStore.save_world(dir, w.hero_data, loaded["rng"], w)).is_equal(OK)
	var again := SaveStore.load_world(dir, db)
	assert_bool(again["ok"]).is_true()
	assert_bool(Liquids.is_flammable((again["world"] as World).active, h.pos)).is_true()


class EventListener:
	extends Part
	var heard: Array = []
	var veto_heat := false

	func wants(event_id: StringName) -> bool:
		return GameEvent.RESERVED.has(event_id)

	func handle(ev: GameEvent) -> void:
		heard.append(ev.id)
		if ev.id == &"heat_applied" and veto_heat:
			ev.veto("fireproof")


class TickListener:
	extends Part
	var heard: Array[int] = []

	func wants(event_id: StringName) -> bool:
		return event_id == &"turn_tick"

	func handle(ev: GameEvent) -> void:
		heard.append(int(ev.data["turns"]))
