class_name Scenarios
extends RefCounted
## Hand-built encounters. Pass the hero's persistent body so wounds carry over;
## without one a fresh body is used (tests, practice).
##
## Bell orchard (slot 0..7, F = front, B = back):
##   slot 1 F: hero     slot 3 F: moth procession     slot 5 B: hanging bell     slot 6 F: warden
## A blind bronze warden attacks warm light or the last sound it heard.
##
## Patrol hall:
##   slot 1 F: hero     slot 4 B: rail hound     slot 6 F: rail hound
## Rail hounds track the hero wherever they stand and go for the limbs. Reach slot 8 to slip past.

const IDS: PackedStringArray = ["bell_orchard", "patrol_hall"]


static func build(scenario_id: String, encounter_id: String, seed_value: int, hero_body: Body = null) -> Encounter:
	match scenario_id:
		"bell_orchard":
			return bell_orchard(encounter_id, seed_value, false, hero_body)
		"patrol_hall":
			return patrol_hall(encounter_id, seed_value, hero_body)
	assert(false, "unknown scenario %s" % scenario_id)
	return null


static func _hero(hero_body: Body) -> Combatant:
	var hero := Combatant.new("hero", "survivor", Combatant.TEAM_PLAYER, hero_body if hero_body != null else Body.humanoid(8, 4, 4))
	hero.attack_damage = 2
	return hero


static func bell_orchard(encounter_id: String, seed_value: int, practice: bool = false, hero_body: Body = null) -> Encounter:
	var enc := Encounter.new(encounter_id, RngStreams.new(seed_value))
	enc.practice = practice
	enc.add_combatant(_hero(hero_body), 1)

	var moths := Combatant.new("moths", "moth_procession", Combatant.TEAM_ALLY, Body.single("swarm", 3))
	moths.tags = PackedStringArray(["warm_light"])
	enc.add_combatant(moths, 3)

	enc.add_prop(Prop.new("bell", "bell", 5, CombatLine.BACK))

	var warden := Combatant.new("warden", "bronze_warden", Combatant.TEAM_ENEMY, Body.humanoid(10, 5, 5))
	warden.tags = PackedStringArray(["hunts_sound", "hunts_light"])
	warden.attack_damage = 3
	enc.add_combatant(warden, 6)

	enc.start()
	return enc


static func patrol_hall(encounter_id: String, seed_value: int, hero_body: Body = null) -> Encounter:
	var enc := Encounter.new(encounter_id, RngStreams.new(seed_value))
	enc.add_combatant(_hero(hero_body), 1)
	for spec in [["hound_a", 4, CombatLine.BACK], ["hound_b", 6, CombatLine.FRONT]]:
		var hound := Combatant.new(spec[0], "rail_hound", Combatant.TEAM_ENEMY, Body.humanoid(6, 3, 3))
		hound.tags = PackedStringArray(["tracks_hero"])
		hound.attack_damage = 1
		hound.aim_parts = PackedStringArray(["leg_l", "arm_r", "leg_r", "arm_l"])
		enc.add_combatant(hound, spec[1], spec[2])
	enc.start()
	return enc
