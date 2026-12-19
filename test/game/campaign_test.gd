extends GdUnitTestSuite
## M3 gate: the loop works end to end, home changes the district, and nothing pays twice.

const SAVE_PATH := "user://test_campaign_save.json"


func before_test() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)


func _play(campaign: Campaign, trace: Array) -> void:
	var problem := DevTraces.play(campaign, trace)
	assert_str(problem).is_empty()


## A campaign that has scavenged once and built the given structure on the powered plot.
func _with_structure(structure_id: String) -> Campaign:
	var campaign := Campaign.new(42)
	_play(campaign, DevTraces.SCAVENGE)
	assert_int(campaign.settlement.salvage).is_equal(3)
	_play(campaign, ["build:%s:0" % structure_id])
	return campaign


func _fights_seen(campaign: Campaign) -> int:
	var count := 0
	for line in campaign.journal:
		if line.begins_with("A fight starts"):
			count += 1
	return count


func test_signal_loft_route_empties_the_patrol_hall() -> void:
	var campaign := _with_structure("signal_loft")
	_play(campaign, ["depart", "go:concourse", "go:ticket_hall", "go:signal_box", "speaker",
		"go:ticket_hall", "go:concourse", "go:platform"] + DevTraces.SLIP_ORCHARD)
	var before := _fights_seen(campaign)
	_play(campaign, ["go:patrol_hall"])
	assert_str(campaign.state).is_equal(Campaign.STATE_DISTRICT)
	assert_int(_fights_seen(campaign)).is_equal(before)
	_play(campaign, ["go:conservatory", "sluice"])
	assert_bool(campaign.district.sluice_open).is_true()


func test_speaker_needs_the_loft_and_the_signal_box() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse", "go:ticket_hall", "go:signal_box"])
	assert_str(campaign.trigger_speaker()).is_equal("no_signal_loft")
	var loft := _with_structure("signal_loft")
	_play(loft, ["depart", "go:concourse"])
	assert_str(loft.trigger_speaker()).is_equal("no_speaker_here")


func test_rain_garden_route_reaches_the_sluice_without_a_fight() -> void:
	var campaign := _with_structure("rain_garden")
	var before := _fights_seen(campaign)
	_play(campaign, ["depart", "go:concourse", "go:flooded_track", "go:tunnel", "go:conservatory", "sluice"])
	assert_int(_fights_seen(campaign)).is_equal(before)
	assert_bool(campaign.district.sluice_open).is_true()


func test_without_a_project_the_flooded_track_is_blocked() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse", "go:flooded_track"])
	assert_str(campaign.go("tunnel")).is_equal("too deep to cross without a reed bridge")


func test_a_structure_off_power_does_nothing_in_the_field() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, DevTraces.SCAVENGE + ["build:rain_garden:1", "depart", "go:concourse", "go:flooded_track"])
	assert_str(campaign.go("tunnel")).is_not_empty()


func test_third_route_slips_through_both_fights() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse", "go:platform"])
	assert_str(campaign.state).is_equal(Campaign.STATE_FIGHT)
	_play(campaign, DevTraces.SLIP_ORCHARD)
	assert_str(campaign.state).is_equal(Campaign.STATE_DISTRICT)
	_play(campaign, ["go:patrol_hall"])
	assert_str(campaign.state).is_equal(Campaign.STATE_FIGHT)
	_play(campaign, DevTraces.SLIP_PATROL)
	assert_str(campaign.state).is_equal(Campaign.STATE_DISTRICT)
	_play(campaign, ["go:conservatory", "sluice"])
	assert_bool(campaign.district.sluice_open).is_true()
	# Hounds went for the limbs on the way: the wounds persist outside the fight.
	assert_int(campaign.hero.body.part("leg_l").hp).is_less(4)


func test_hounds_target_the_torso_once_a_limb_is_crippled() -> void:
	var body := Body.humanoid(8, 4, 4)
	body.take_damage("leg_l", 4)
	var enc := Scenarios.patrol_hall("p", 42, body)
	assert_str((enc.intents["hound_a"] as Intent).target_part).is_equal("torso")


func test_shortcut_opened_once_stays_open_for_later_expeditions() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse"])
	assert_str(campaign.go("overpass")).is_equal("chained from the other side")
	var garden := _with_structure("rain_garden")
	_play(garden, ["depart", "go:concourse", "go:flooded_track", "go:tunnel", "go:conservatory",
		"go:overpass", "unchain", "go:concourse", "go:gate", "home"])
	_play(garden, ["defer", "depart", "go:concourse", "go:overpass"])
	assert_str(garden.expedition.room_id).is_equal("overpass")


func test_salvage_banks_once_even_after_reload() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse", "salvage", "go:gate", "home"])
	assert_int(campaign.settlement.salvage).is_equal(1)
	assert_int(campaign.save(SAVE_PATH)).is_equal(OK)
	var loaded: Campaign = Campaign.load_from(SAVE_PATH)["campaign"]
	assert_int(loaded.settlement.salvage).is_equal(1)
	assert_bool(loaded.settlement.resolve_return("exp_1", 1)).is_false()
	assert_int(loaded.settlement.salvage).is_equal(1)
	# Taken salvage stays taken.
	assert_int(loaded.district.salvage_left("concourse")).is_equal(0)


func test_cannot_save_mid_expedition() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart"])
	assert_int(campaign.save(SAVE_PATH)).is_equal(ERR_BUSY)
	assert_bool(FileAccess.file_exists(SAVE_PATH)).is_false()


func test_breaking_away_costs_resonance_and_the_last_item() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse", "salvage", "go:platform", "break"])
	assert_str(campaign.expedition.room_id).is_equal("concourse")
	assert_int(campaign.expedition.count(Expedition.ITEM_SALVAGE)).is_equal(0)
	assert_int(campaign.expedition.resonance).is_greater_equal(Expedition.BREAK_AWAY_RESONANCE + 2)


func test_death_puts_the_hero_on_the_memorial_and_a_new_survivor_arrives() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, ["depart", "go:concourse", "salvage", "go:platform"] + DevTraces.SLIP_ORCHARD + ["go:patrol_hall"])
	var turns := 0
	while campaign.state == Campaign.STATE_FIGHT and turns < 40:
		campaign.end_turn()
		turns += 1
	assert_str(campaign.state).is_equal(Campaign.STATE_DEPOT)
	assert_int(campaign.settlement.memorial.size()).is_equal(1)
	assert_str(campaign.hero.display_name).is_equal("Survivor 2")
	assert_int(campaign.settlement.salvage).is_equal(0)
	assert_bool(campaign.hero.body.is_dead()).is_false()


func test_rest_heals_and_scars_crippled_parts() -> void:
	var campaign := Campaign.new(42)
	campaign.hero.body.take_damage("arm_l", 4)
	campaign.hero.body.take_damage("leg_r", 1)
	assert_str(campaign.rest()).is_empty()
	var arm := campaign.hero.body.part("arm_l")
	assert_int(arm.hp).is_equal(4)
	assert_bool(arm.wounds.has("scar")).is_true()
	assert_bool(arm.wounds.has("crippled")).is_false()
	assert_int(campaign.hero.body.part("leg_r").hp).is_equal(4)


func test_build_move_and_reclaim() -> void:
	var campaign := Campaign.new(42)
	assert_str(campaign.build("signal_loft", 0)).is_equal("not_enough_salvage")
	_play(campaign, DevTraces.SCAVENGE + ["build:rain_garden:1"])
	assert_int(campaign.settlement.salvage).is_equal(0)
	assert_int(campaign.settlement.powered_effects().size()).is_equal(0)
	assert_str(campaign.move_structure(1, 0)).is_empty()
	assert_bool(campaign.settlement.powered_effects().has("reed_bridge")).is_true()
	assert_str(campaign.reclaim(0)).is_empty()
	assert_int(campaign.settlement.salvage).is_equal(2)
	assert_bool(campaign.settlement.plots.is_empty()).is_true()


func test_first_homecoming_opens_an_offer_from_recorded_deeds() -> void:
	var campaign := Campaign.new(42)
	_play(campaign, DevTraces.LURE_HOME)
	assert_str(campaign.state).is_equal(Campaign.STATE_OFFER)
	var reasons: Array = []
	for choice: Dictionary in campaign.offer["choices"]:
		reasons.append_array(choice["reasons"])
	for deed_id: String in reasons:
		assert_bool(campaign.deed_archive.has(deed_id)).is_true()


func test_version_1_hero_save_migrates() -> void:
	var hero := Hero.new("old", "Old Survivor")
	hero.evolutions.append("second_wind")
	SaveStore.write_json(SAVE_PATH, {"version": 1, "hero": hero.to_dict(), "rng": RngStreams.new(5).to_dict()})
	var loaded := Campaign.load_from(SAVE_PATH)
	assert_bool(loaded["ok"]).is_true()
	var campaign: Campaign = loaded["campaign"]
	assert_str(campaign.hero.display_name).is_equal("Old Survivor")
	assert_str(campaign.state).is_equal(Campaign.STATE_DEPOT)
	assert_int(campaign.hero.body.part("torso").hp).is_equal(8)


func test_tracker_telegraph_follows_the_hero_when_they_move() -> void:
	var enc := Scenarios.patrol_hall("p", 42)
	assert_bool(enc.act({"type": "move", "slot": 2})["ok"]).is_true()
	assert_int((enc.intents["hound_a"] as Intent).target_slot).is_equal(2)
	assert_int((enc.intents["hound_b"] as Intent).target_slot).is_equal(2)
