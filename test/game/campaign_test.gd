extends GdUnitTestSuite
## The loop end to end: provisions, routes, fights, levels and milestones, saves.

const SAVE_PATH := "user://test_campaign_save.json"


func before_test() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)


func _play(campaign: Campaign, trace: Array) -> void:
	var problem := DevTraces.play(campaign, trace)
	assert_str(problem).is_empty()


## Scavenges once (so there is salvage for provisions too), then builds on the powered plot.
func _with_structure(structure_id: String) -> Campaign:
	var campaign := Campaign.new(42)
	_play(campaign, DevTraces.SCAVENGE + ["build:%s:0" % structure_id])
	return campaign


func _fights_seen(campaign: Campaign) -> int:
	var count := 0
	for line in campaign.journal:
		if line.begins_with("A fight starts"):
			count += 1
	return count


func test_every_dev_trace_plays_cleanly() -> void:
	for trace_name in ["scavenge", "depot_loft", "map_loft", "map_garden", "orchard_fight", "patrol_fight", "selection"]:
		var campaign := Campaign.new(42)
		assert_str(DevTraces.play(campaign, DevTraces.by_name(trace_name))).is_empty()


# --- provisions and the pack ----------------------------------------------------------

func test_provisions_cost_salvage_and_can_be_returned_before_leaving() -> void:
	var campaign := Campaign.new(42)
	assert_int(campaign.settlement.salvage).is_equal(Settlement.STARTING_SALVAGE)
	_play(campaign, ["buy:crowbar", "buy:torch"])
	assert_int(campaign.settlement.salvage).is_equal(Settlement.STARTING_SALVAGE - 3)
	assert_str(campaign.buy("tonic")).is_equal("not_enough_salvage")
	assert_str(campaign.unbuy("crowbar")).is_empty()
	assert_int(campaign.settlement.salvage).is_equal(Settlement.STARTING_SALVAGE - 1)


func test_unused_provisions_are_lost_at_homecoming() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["buy:torch", "depart", "go:concourse", "salvage", "go:gate", "home"])
	assert_int(campaign.settlement.salvage).is_equal(Settlement.STARTING_SALVAGE - 1 + 1)
	assert_dict(campaign.provisions).is_empty()


func test_pack_stacks_and_fills() -> void:
	var pack := Inventory.new()
	assert_int(pack.add("salvage", 7)).is_equal(0)
	assert_int(pack.slots.size()).is_equal(2)  # stacks of 5 and 2
	assert_int(pack.room_for("salvage")).is_equal(3 + 6 * 5)
	for i in 6:
		pack.add("torch", 4)
	assert_bool(pack.is_full()).is_true()
	assert_int(pack.add("salvage", 4)).is_equal(1)  # tops up the open stack only
	assert_bool(pack.remove("salvage", 6)).is_true()
	assert_int(pack.count("salvage")).is_equal(4)


func test_full_pack_leaves_loot_on_the_floor_until_you_drop_something() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart"])
	for i in Inventory.SLOTS:
		campaign.expedition.pack.add("torch", 4)
	_play(campaign, ["go:concourse"])
	assert_str(campaign.take_salvage()).is_equal("pack_full")
	_play(campaign, ["drop:0", "salvage"])
	assert_int(campaign.expedition.count("salvage")).is_equal(1)


# --- light, curios, resonance ---------------------------------------------------------

func test_curios_react_to_the_right_provision() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["buy:crowbar", "depart", "go:concourse", "go:ticket_hall"])
	_play(campaign, ["search"])  # locked: nothing happens, the curio stays
	assert_bool(campaign.district.curio_of("ticket_hall").is_empty()).is_false()
	assert_str(campaign.search("torch")).is_equal("no_effect")
	_play(campaign, ["search:crowbar"])
	assert_int(campaign.expedition.count("salvage")).is_equal(3)
	assert_int(campaign.expedition.count("crowbar")).is_equal(0)  # it snapped
	assert_bool(campaign.district.curio_of("ticket_hall").is_empty()).is_true()


func test_bare_hands_cost_a_wound() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse", "search"])
	assert_int(campaign.hero.body.part("arm_r").hp).is_equal(3)
	assert_int(campaign.expedition.count("salvage")).is_equal(1)


func test_light_runs_out_and_the_dark_means_ambush() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["buy:torch", "depart", "go:concourse", "go:ticket_hall", "go:concourse", "go:ticket_hall"])
	assert_bool(campaign.expedition.is_dark()).is_true()
	assert_bool(campaign.expedition.fight_options()["ambush"]).is_true()
	_play(campaign, ["torch"])
	assert_int(campaign.expedition.light).is_equal(Expedition.TORCH_LIGHT)
	assert_bool(campaign.expedition.fight_options()["ambush"]).is_false()


func test_high_resonance_sharpens_enemy_attacks_and_tonic_lowers_it() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["buy:tonic", "depart"])
	campaign.expedition.resonance = Expedition.RESONANCE_DANGER
	assert_int(campaign.expedition.fight_options()["damage_bonus"]).is_equal(1)
	_play(campaign, ["tonic"])
	assert_int(campaign.expedition.resonance).is_equal(Expedition.RESONANCE_DANGER - Expedition.TONIC_RELIEF)
	var enc := Scenarios.bell_orchard("e", 1, false, null, {"damage_bonus": 1})
	assert_int(enc.intent_of("warden").damage).is_equal(4)


# --- routes ---------------------------------------------------------------------------

func test_signal_loft_route_empties_the_patrol_hall() -> void:
	var campaign := _with_structure("signal_loft")
	_play(campaign, DevTraces.TO_ORCHARD + DevTraces.WIN_ORCHARD + ["go:concourse", "go:ticket_hall", "go:signal_box", "speaker",
		"go:ticket_hall", "go:concourse", "go:platform"])
	var before := _fights_seen(campaign)
	_play(campaign, ["go:patrol_hall"])
	assert_str(campaign.state).is_equal(Campaign.STATE_DISTRICT)
	assert_int(_fights_seen(campaign)).is_equal(before)
	_play(campaign, ["go:conservatory"])
	assert_str(campaign.open_sluice()).is_empty()


func test_speaker_needs_the_loft_and_the_signal_box() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse", "go:ticket_hall", "go:signal_box"])
	assert_str(campaign.trigger_speaker()).is_equal("no_signal_loft")
	var loft := _with_structure("signal_loft")
	_play(loft, ["depart", "go:concourse"])
	assert_str(loft.trigger_speaker()).is_equal("no_speaker_here")


func test_rain_garden_route_reaches_the_sluice_without_a_fight() -> void:
	var campaign := _with_structure("rain_garden")
	_play(campaign, ["depart", "go:concourse", "go:flooded_track", "go:tunnel", "go:conservatory", "sluice"])
	assert_int(_fights_seen(campaign)).is_equal(0)
	assert_int(campaign.settlement.salvage).is_greater_equal(0)
	assert_bool(campaign.district.sluice_open).is_true()


func test_without_a_project_the_flooded_track_is_blocked() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse", "go:flooded_track"])
	assert_str(campaign.go("tunnel")).is_equal("too deep to cross without a reed bridge")


func test_a_structure_off_power_does_nothing_in_the_field() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["build:rain_garden:1", "depart", "go:concourse", "go:flooded_track"])
	assert_str(campaign.go("tunnel")).is_not_empty()


func test_third_route_fights_through_both_rooms() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, DevTraces.TO_ORCHARD)
	assert_str(campaign.state).is_equal(Campaign.STATE_FIGHT)
	_play(campaign, DevTraces.WIN_ORCHARD)
	assert_str(campaign.state).is_equal(Campaign.STATE_DISTRICT)
	assert_bool(campaign.district.cleared.has("platform")).is_true()
	_play(campaign, ["go:patrol_hall"])
	_play(campaign, DevTraces.WIN_PATROL)
	assert_str(campaign.state).is_equal(Campaign.STATE_OFFER)  # level 3 reached: first Skill Selection
	_play(campaign, ["defer"])
	assert_str(campaign.state).is_equal(Campaign.STATE_DISTRICT)
	# Hounds went for the limbs: the wounds persist outside the fight.
	assert_bool(campaign.hero.body.part("leg_l").is_crippled()).is_true()
	_play(campaign, ["go:conservatory", "sluice"])
	assert_bool(campaign.district.sluice_open).is_true()


func test_shortcut_opened_once_stays_open_for_later_expeditions() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse"])
	assert_str(campaign.go("overpass")).is_equal("chained from the other side")
	var garden := _with_structure("rain_garden")
	_play(garden, ["depart", "go:concourse", "go:flooded_track", "go:tunnel", "go:conservatory",
		"go:overpass", "unchain", "go:concourse", "go:gate"])
	if garden.state == Campaign.STATE_OFFER:
		_play(garden, ["defer"])
	_play(garden, ["home", "depart", "go:concourse", "go:overpass"])
	assert_str(garden.expedition.room_id).is_equal("overpass")


# --- levels and Skill Selection ------------------------------------------------------

func test_levels_strengthen_the_body_a_little() -> void:
	var hero := Hero.new("h", "H")
	var reached := hero.gain_xp(Hero.LEVEL_XP[2])
	assert_array(Array(reached)).is_equal([2, 3])
	assert_int(hero.body.part("torso").max_hp).is_equal(10)


func test_no_skill_selection_at_homecoming_before_a_milestone() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, DevTraces.TO_ORCHARD + DevTraces.WIN_ORCHARD + ["go:concourse", "go:gate", "home"])
	assert_int(campaign.hero.level).is_less(Hero.SKILL_MILESTONES[0])
	assert_str(campaign.state).is_equal(Campaign.STATE_DEPOT)
	assert_bool(campaign.offer.is_empty()).is_true()


func test_skill_selection_opens_where_the_milestone_level_is_reached() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, DevTraces.by_name("selection"))
	assert_int(campaign.hero.level).is_greater_equal(Hero.SKILL_MILESTONES[0])
	assert_str(campaign.state).is_equal(Campaign.STATE_OFFER)
	# The options trace to recorded deeds: the bell lure.
	var ids := Traces.offered_ids(campaign.offer)
	assert_bool(ids.has("borrowed_peal")).is_true()
	for choice: Dictionary in campaign.offer["choices"]:
		for deed_id: String in choice["reasons"]:
			assert_bool(campaign.deed_archive.has(deed_id)).is_true()
	_play(campaign, ["choose:borrowed_peal"])
	assert_str(campaign.state).is_equal(Campaign.STATE_DISTRICT)  # back to where you were
	assert_bool(campaign.hero.available_actions(campaign.db).has("cast_sound")).is_true()


func test_a_deferred_selection_can_be_reopened() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, DevTraces.by_name("selection") + ["defer"])
	assert_str(campaign.state).is_equal(Campaign.STATE_DISTRICT)
	_play(campaign, ["select"])
	assert_str(campaign.state).is_equal(Campaign.STATE_OFFER)


# --- saves, death, depot ------------------------------------------------------------

func test_salvage_banks_once_even_after_reload() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse", "salvage", "go:gate", "home"])
	var banked := campaign.settlement.salvage
	assert_int(campaign.save(SAVE_PATH)).is_equal(OK)
	var loaded: Campaign = Campaign.load_from(SAVE_PATH)["campaign"]
	assert_int(loaded.settlement.salvage).is_equal(banked)
	assert_bool(loaded.settlement.resolve_return("exp_1", 1)).is_false()
	assert_int(loaded.settlement.salvage).is_equal(banked)
	assert_int(loaded.district.salvage_left("concourse")).is_equal(0)


func test_cannot_save_mid_expedition() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart"])
	assert_int(campaign.save(SAVE_PATH)).is_equal(ERR_BUSY)
	assert_bool(FileAccess.file_exists(SAVE_PATH)).is_false()


func test_breaking_away_costs_resonance_and_an_item() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["buy:torch", "depart", "go:concourse", "go:platform", "break"])
	assert_str(campaign.expedition.room_id).is_equal("concourse")
	assert_int(campaign.expedition.count("torch")).is_equal(0)
	assert_int(campaign.expedition.resonance).is_greater_equal(Expedition.BREAK_AWAY_RESONANCE + 2)


func test_death_puts_the_hero_on_the_memorial_and_a_new_survivor_arrives() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, DevTraces.TO_ORCHARD + DevTraces.WIN_ORCHARD + ["go:patrol_hall"])
	var rounds := 0
	while campaign.state == Campaign.STATE_FIGHT and rounds < 60:
		campaign.end_turn()
		rounds += 1
	assert_str(campaign.state).is_equal(Campaign.STATE_DEPOT)
	assert_int(campaign.settlement.memorial.size()).is_equal(1)
	assert_str(campaign.hero.display_name).is_equal("Survivor 2")
	assert_int(campaign.hero.level).is_equal(1)


func test_rest_heals_scars_and_clears_deaths_door() -> void:
	var campaign := Campaign.new(42)
	campaign.hero.body.take_damage("arm_l", 4)
	campaign.hero.body.part("torso").wounds.append(Encounter.WOUND_DEATHS_DOOR)
	assert_str(campaign.rest()).is_empty()
	var arm := campaign.hero.body.part("arm_l")
	assert_int(arm.hp).is_equal(4)
	assert_bool(arm.wounds.has("scar")).is_true()
	assert_bool(campaign.hero.body.part("torso").wounds.has(Encounter.WOUND_DEATHS_DOOR)).is_false()


func test_build_move_and_reclaim() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["build:rain_garden:1"])
	assert_str(campaign.build("signal_loft", 0)).is_equal("not_enough_salvage")
	assert_int(campaign.settlement.powered_effects().size()).is_equal(0)
	assert_str(campaign.move_structure(1, 0)).is_empty()
	assert_bool(campaign.settlement.powered_effects().has("reed_bridge")).is_true()
	assert_str(campaign.reclaim(0)).is_empty()
	assert_int(campaign.settlement.salvage).is_equal(Settlement.STARTING_SALVAGE - 1)
	assert_bool(campaign.settlement.plots.is_empty()).is_true()


func test_version_1_hero_save_migrates() -> void:
	var hero := Hero.new("old", "Old Survivor")
	hero.evolutions.append("second_wind")
	var data := hero.to_dict()
	data.erase("level")
	data.erase("xp")
	data["milestone"] = 1
	SaveStore.write_json(SAVE_PATH, {"version": 1, "hero": data, "rng": RngStreams.new(5).to_dict()})
	var loaded := Campaign.load_from(SAVE_PATH)
	assert_bool(loaded["ok"]).is_true()
	var campaign: Campaign = loaded["campaign"]
	assert_str(campaign.hero.display_name).is_equal("Old Survivor")
	assert_str(campaign.state).is_equal(Campaign.STATE_DEPOT)
	assert_int(campaign.hero.level).is_equal(Hero.SKILL_MILESTONES[0])
	assert_int(campaign.hero.selections_due()).is_equal(0)


func test_tracker_telegraph_follows_the_hero_when_they_move() -> void:
	var enc := Scenarios.patrol_hall("p", 42)
	assert_bool(enc.act({"type": "move", "slot": 1})["ok"]).is_true()
	# Both hounds have acted and re-planned on the hero's new slot.
	assert_int((enc.intents["hound_a"] as Intent).target_slot).is_equal(1)
	assert_int((enc.intents["hound_b"] as Intent).target_slot).is_equal(1)


func test_hounds_target_the_torso_once_a_limb_is_crippled() -> void:
	var body := Body.humanoid(8, 4, 4)
	body.take_damage("leg_l", 4)
	var enc := Scenarios.patrol_hall("p", 42, body)
	assert_str((enc.intents["hound_a"] as Intent).target_part).is_equal("torso")
