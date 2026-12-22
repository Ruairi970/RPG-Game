extends GdUnitTestSuite
## Q6 Task 1: each archetype starts with its own kit, as Qud's callings do, worn on a body whose
## parts hold one item each; armour guards the parts it covers.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


## Butchers have the martial and wild aspects; Electricians the craft and learned ones.
func _hero(archetype: String) -> Hero:
	var origin := "electrician" if archetype == "artificer" else "butcher"
	return Hero.create(db, "h", "T", origin, "ordinary", PackedStringArray(), "coppervein", archetype)["hero"] as Hero


func _carried(z: Zone) -> Array:
	var inv := z.hero().get_part("Inventory") as Inventory
	return Array(inv.items).map(func(i: String) -> String: return (z.entities[i] as Entity).blueprint)


func _worn(z: Zone) -> Dictionary:
	var out := {}
	var inv := z.hero().get_part("Inventory") as Inventory
	for slot: String in inv.worn:
		out[slot] = (z.entities[str(inv.worn[slot])] as Entity).blueprint
	return out


func _wielded(z: Zone) -> String:
	var inv := z.hero().get_part("Inventory") as Inventory
	return (z.entities[inv.wielded] as Entity).blueprint if inv.wielded != "" else ""


func _id_of(z: Zone, blueprint: String) -> String:
	for i: String in (z.hero().get_part("Inventory") as Inventory).items:
		if (z.entities[i] as Entity).blueprint == blueprint:
			return i
	return ""


func test_each_archetype_starts_with_its_kit() -> void:
	var breaker := Zones.build("church_bay", _hero("breaker"), db)
	assert_str(_wielded(breaker)).is_equal("cudgel")
	assert_dict(_worn(breaker)).is_equal({"body": "padded_jacket", "arm_l": "buckler"})
	for bp in ["torch", "waterskin", "whetstone"]:
		assert_bool(_carried(breaker).has(bp)).override_failure_message(bp).is_true()
	var wild := Zones.build("church_bay", _hero("wildcaller"), db)
	assert_str(_wielded(wild)).is_equal("short_bow")
	assert_dict(_worn(wild)).is_equal({"back": "oilskin_cloak"})
	assert_int(_carried(wild).count("arrow")).is_equal(12)
	for bp in ["bone_whistle", "snare", "torch", "waterskin"]:
		assert_bool(_carried(wild).has(bp)).override_failure_message(bp).is_true()
	var art := Zones.build("church_bay", _hero("artificer"), db)
	assert_str(_wielded(art)).is_equal("hatchet")
	assert_dict(_worn(art)).is_equal({"body": "leather_apron"})
	assert_int(Crafting.count(art, art.hero(), "scrap_iron")).is_equal(2)  # one stack of two
	for bp in ["toolkit", "lamp_oil_flask", "torch", "waterskin"]:
		assert_bool(_carried(art).has(bp)).override_failure_message(bp).is_true()
	# The Q5 test kit (rocks, a noisemaker, a sling) is gone.
	for bp in ["sling", "noisemaker", "rock"]:
		assert_bool(_carried(breaker).has(bp)).override_failure_message(bp).is_false()
	# Creation's summary lists the kit, as Qud's does.
	var draft := CreationDraft.new(db)
	draft.choose("origin", "electrician")
	draft.choose("archetype", "artificer")
	assert_str("\n".join(draft.summary())).contains("Hatchet (held)")
	assert_str("\n".join(draft.summary())).contains("Leather apron (worn)")
	assert_str("\n".join(draft.summary())).contains("2 scrap iron")


func test_wear_and_take_off_use_slots() -> void:
	var z := Zones.build("church_bay", _hero("wildcaller"), db)
	var inv := z.hero().get_part("Inventory") as Inventory
	var jacket := db.blueprints.spawn("padded_jacket", "spare_jacket")
	z.give(z.hero(), jacket)
	var r := z.act({"type": "wear", "item": "spare_jacket"})
	assert_bool(r["ok"]).override_failure_message(str(r)).is_true()
	assert_str(str(inv.worn.get("body", ""))).is_equal("spare_jacket")
	# A second body garment has no free slot.
	var apron := db.blueprints.spawn("leather_apron", "spare_apron")
	z.give(z.hero(), apron)
	assert_str(str(z.act({"type": "wear", "item": "spare_apron"})["reason"])).is_equal("no_free_slot")
	# Things that aren't worn can't be.
	assert_str(str(z.act({"type": "wear", "item": _id_of(z, "torch")})["reason"])).is_equal("not_wearable")
	assert_bool(z.act({"type": "take_off", "item": "spare_jacket"})["ok"]).is_true()
	assert_bool(inv.worn.has("body")).is_false()
	assert_bool(inv.items.has("spare_jacket")).is_true()  # still carried
	assert_str(str(z.act({"type": "take_off", "item": "spare_jacket"})["reason"])).is_equal("not_worn")
	# A worn thing that leaves your hands is no longer worn.
	var cloak := str(inv.worn["back"])
	z.act({"type": "throw", "item": cloak, "to": z.hero().pos + Vector2i(1, 0)})
	assert_bool(inv.worn.has("back")).is_false()


func test_armour_protects_the_parts_it_covers() -> void:
	var z := Zones.build("church_bay", _hero("breaker"), db)
	var h := z.hero()
	# Padded jacket: torso and both arms 1. Buckler on the left arm: 2 more there.
	assert_int(Combat.armor_value(h, "torso", z)).is_equal(1)
	assert_int(Combat.armor_value(h, "arm_r", z)).is_equal(1)
	assert_int(Combat.armor_value(h, "arm_l", z)).is_equal(3)
	assert_int(Combat.armor_value(h, "leg_l", z)).is_equal(0)
	assert_int(Combat.armor_value(h, "head", z)).is_equal(0)
	z.act({"type": "take_off", "item": str((h.get_part("Inventory") as Inventory).worn["body"])})
	assert_int(Combat.armor_value(h, "torso", z)).is_equal(0)
	assert_int(Combat.armor_value(h, "arm_l", z)).is_equal(2)


func test_severed_arm_drops_what_it_wore() -> void:
	var z := Zones.build("church_bay", _hero("breaker"), db)
	var h := z.hero()
	var inv := h.get_part("Inventory") as Inventory
	var buckler := str(inv.worn["arm_l"])
	assert_bool(z.sever(h, "arm_l", null)).is_true()
	assert_bool(inv.worn.has("arm_l")).is_false()
	assert_bool(inv.items.has(buckler)).is_false()
	assert_that((z.entities[buckler] as Entity).pos).is_equal(h.pos)
	assert_int(Combat.armor_value(h, "torso", z)).is_equal(1)  # the jacket stays on
