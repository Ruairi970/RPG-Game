extends GdUnitTestSuite
## Bones 3, Task 5: the salt rite (Caves of Qud's water ritual), tradeable secrets, true gossip,
## trainers, and the oathbreaker.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func _bay() -> World:
	var w := World.new_game(_hero(), db, "church_bay", 7 * 60)
	return w


func _beside(w: World, eid: String) -> void:
	var target: Entity = w.active.entities[eid]
	var h := w.active.hero()
	h.pos = Zone.CARRIED
	h.pos = w.active.place_near(h, target.pos)
	w.active.plan_all()


func _ids(view: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for c: Dictionary in view.get("choices", []):
		out.append(str(c["id"]))
	return out


func _choice(view: Dictionary, choice_id: String) -> Dictionary:
	for c: Dictionary in view.get("choices", []):
		if str(c["id"]) == choice_id:
			return c
	return {}


func test_first_rite_moves_standing() -> void:
	var w := _bay()
	_beside(w, "siobhan")
	var view := Talk.open(w, "siobhan")
	assert_bool(_ids(view).has("base_rite")).is_true()
	var before := w.hero_data.reputation_with("islanders")
	view = Talk.choose(w, "base_rite")
	assert_bool(view["ok"]).is_true()
	assert_int(w.hero_data.reputation_with("islanders")).is_equal(before + Rite.FIRST_RITE_WARY)
	assert_int(Rite.balance(w.hero_data, "siobhan")).is_equal(Rite.START_BALANCE)
	assert_str(str(view["text"])).contains("salt")
	# Only once: the start node now offers to go on with the rite, not to begin it.
	view = Talk.choose(w, "base_back")
	assert_bool(_ids(view).has("base_rite")).is_false()
	assert_bool(_ids(view).has("base_rite_again")).is_true()


func test_balance_spent_on_secret_and_follow() -> void:
	var w := _bay()
	_beside(w, "siobhan")
	Talk.open(w, "siobhan")
	var view := Talk.choose(w, "base_rite")
	var buy := _choice(view, "rite_buy_secret")
	assert_bool(buy["enabled"]).is_true()
	var xp := w.hero_data.xp
	view = Talk.choose(w, "rite_buy_secret")
	assert_int(Rite.balance(w.hero_data, "siobhan")).is_equal(Rite.START_BALANCE - Rite.SECRET_COST)
	assert_bool(w.hero_data.secrets.has("boathouse_cache")).is_true()
	assert_int(w.hero_data.xp - xp).is_equal(Secret.XP)
	assert_bool(_ids(view).has("rite_buy_secret")).is_false()  # each secret once
	var follow := _choice(view, "rite_follow")
	assert_bool(follow["enabled"]).is_false()  # needs 100
	assert_str(str(follow["why"])).contains("100")
	# Sharing what you know earns balance back: here, true gossip about the dead.
	w.active.hurt(w.active.entities["cathal"], "head", 99, null)
	view = Talk.choose(w, "base_back")
	view = Talk.choose(w, "base_rite_again")
	assert_bool(_ids(view).has("rite_gossip")).is_true()
	view = Talk.choose(w, "rite_gossip")
	assert_int(Rite.balance(w.hero_data, "siobhan")).is_equal(Rite.START_BALANCE - Rite.SECRET_COST + Rite.GOSSIP_GAIN)
	view = Talk.choose(w, "rite_follow")
	assert_str((w.active.entities["siobhan"].get_part("Brain") as Brain).leader()).is_equal(w.active.hero_id)


func test_gossip_comes_from_true_deeds() -> void:
	var w := _bay()
	_beside(w, "siobhan")
	Talk.open(w, "siobhan")
	var view := Talk.choose(w, "base_rite")
	assert_bool(_ids(view).has("rite_gossip")).is_false()  # nothing has happened yet
	w.active.hurt(w.active.entities["cathal"], "head", 99, w.active.hero())
	assert_str(Rite.gossip_for(w, "siobhan")).contains("Cathal")
	view = Talk.choose(w, "base_back")
	view = Talk.choose(w, "base_rite_again")
	view = Talk.choose(w, "rite_gossip")
	assert_str(Rite.gossip_for(w, "siobhan")).is_equal("")  # told once


func test_trainer_teaches_a_skill_rank() -> void:
	var w := _bay()
	_beside(w, "cathal")
	Talk.open(w, "cathal")
	var view := Talk.choose(w, "base_rite")
	var learn := _choice(view, "rite_learn")
	assert_bool(learn.is_empty()).is_false()
	var skill := Rite.teaches(w.active.entities["cathal"])
	var rank := w.hero_data.skill_rank(skill)
	Talk.choose(w, "rite_learn")
	assert_int(w.hero_data.skill_rank(skill)).is_equal(rank + 1)
	assert_str(str(w.hero_data.skill_sources[skill][-1])).is_equal("trainer:cathal")


func test_only_your_kill_breaks_the_oath() -> void:
	var w := _bay()
	_beside(w, "cathal")
	Talk.open(w, "cathal")
	Talk.choose(w, "base_rite")
	w.talking = {}
	var before := w.hero_data.reputation_with("mainlanders")
	w.active.hurt(w.active.entities["cathal"], "head", 99, w.active.entities["system_ram"])
	assert_bool(w.hero_data.flags.has("oathbreaker")).is_false()
	var w2 := _bay()
	_beside(w2, "siobhan")
	Talk.open(w2, "siobhan")
	Talk.choose(w2, "base_rite")
	w2.talking = {}
	w2.active.hurt(w2.active.entities["siobhan"], "head", 99, w2.active.hero())
	assert_bool(w2.hero_data.flags.has("oathbreaker")).is_true()
	assert_int(w2.hero_data.reputation_with("mainlanders")).is_equal(before - Rite.OATHBREAKER_COST)
