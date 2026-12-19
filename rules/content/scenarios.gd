class_name Scenarios
extends RefCounted
## Hand-built test encounters. The drowned bell orchard is the spec's worked example:
## a blind bronze warden attacks warm light or the last sound it heard.
##
## Layout (slot 0..7, F = front, B = back):
##   slot 1 F: hero     slot 3 F: moth procession     slot 5 B: hanging bell     slot 6 F: warden


static func bell_orchard(encounter_id: String, seed_value: int, practice: bool = false) -> Encounter:
	var enc := Encounter.new(encounter_id, RngStreams.new(seed_value))
	enc.practice = practice

	var hero := Combatant.new("hero", "survivor", Combatant.TEAM_PLAYER, Body.humanoid(8, 4, 4))
	hero.attack_damage = 2
	enc.add_combatant(hero, 1)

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
