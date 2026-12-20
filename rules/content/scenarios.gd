class_name Scenarios
extends RefCounted
## Hand-built encounters. Pass the hero's persistent body so wounds carry over;
## without one a fresh body is used (tests, practice). Options: {"ambush": bool,
## "damage_bonus": int} come from the expedition (light, Resonance).
##
## Your side is slots 0-3 (slot 3 = your rank 1); theirs is slots 4-7 (slot 4 = their rank 1).
##
## Bell orchard:
##   slot 2: hero (rank 2)   slot 3: moth procession (rank 1)
##   slot 4 back: hanging bell (their rank 1)   slot 5: bronze warden (their rank 2)
## The blind warden attacks warm light, or the newest sound it heard.
##
## Maintenance hall:
##   slot 2: hero   slot 4: rail hound   slot 5: rail hound
## Fast rail hounds act before you, track you wherever you stand, go for the
## limbs and leave them bleeding.

const IDS: PackedStringArray = ["bell_orchard", "patrol_hall"]
const HERO_SLOT := 2
const HERO_SPEED := 4


static func build(scenario_id: String, encounter_id: String, seed_value: int, hero_body: Body = null, options: Dictionary = {}) -> Encounter:
	match scenario_id:
		"bell_orchard":
			return bell_orchard(encounter_id, seed_value, false, hero_body, options)
		"patrol_hall":
			return patrol_hall(encounter_id, seed_value, hero_body, options)
	assert(false, "unknown scenario %s" % scenario_id)
	return null


static func _hero(hero_body: Body) -> Combatant:
	var hero := Combatant.new("hero", "survivor", Combatant.TEAM_PLAYER, hero_body if hero_body != null else Body.humanoid(8, 4, 4))
	hero.attack_damage = 2
	hero.speed = HERO_SPEED
	return hero


static func _apply(enc: Encounter, options: Dictionary) -> void:
	enc.ambush = bool(options.get("ambush", false))
	enc.damage_bonus = int(options.get("damage_bonus", 0))
	enc.hero_effects = PackedStringArray(options.get("hero_effects", []))
	enc.can_moult = bool(options.get("can_moult", false))
	enc.bandages = int(options.get("bandages", 0))


static func _hero_in(enc: Encounter, hero_body: Body, options: Dictionary) -> void:
	var hero := _hero(hero_body)
	hero.speed = maxi(1, HERO_SPEED + int(options.get("speed_mod", 0)))
	enc.add_combatant(hero, HERO_SLOT)


static func bell_orchard(encounter_id: String, seed_value: int, practice: bool = false, hero_body: Body = null, options: Dictionary = {}) -> Encounter:
	var enc := Encounter.new(encounter_id, RngStreams.new(seed_value))
	enc.practice = practice
	_apply(enc, options)
	_hero_in(enc, hero_body, options)

	var moths := Combatant.new("moths", "moth_procession", Combatant.TEAM_ALLY, Body.single("swarm", 3))
	moths.tags = PackedStringArray(["warm_light"])
	moths.speed = 0
	enc.add_combatant(moths, 3)

	enc.add_prop(Prop.new("bell", "bell", 4, CombatLine.BACK))

	var warden := Combatant.new("warden", "bronze_warden", Combatant.TEAM_ENEMY, Body.humanoid(6, 4, 4))
	warden.tags = PackedStringArray(["hunts_sound", "hunts_light"])
	warden.attack_damage = 3
	warden.speed = 2
	enc.add_combatant(warden, 5)

	enc.start()
	return enc


static func patrol_hall(encounter_id: String, seed_value: int, hero_body: Body = null, options: Dictionary = {}) -> Encounter:
	var enc := Encounter.new(encounter_id, RngStreams.new(seed_value))
	_apply(enc, options)
	_hero_in(enc, hero_body, options)
	for spec in [["hound_a", 4], ["hound_b", 5]]:
		var hound := Combatant.new(spec[0], "rail_hound", Combatant.TEAM_ENEMY, Body.humanoid(4, 3, 3))
		hound.tags = PackedStringArray(["tracks_hero", "causes_bleed"])
		hound.attack_damage = 1
		hound.speed = 6
		hound.aim_parts = PackedStringArray(["leg_l", "arm_r", "leg_r", "arm_l"])
		enc.add_combatant(hound, spec[1])
	enc.start()
	return enc
