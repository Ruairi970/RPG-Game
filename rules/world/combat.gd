class_name Combat
extends RefCounted
## Melee with Caves of Qud's penetration rule and no dice: penetration value (PV) against the
## struck part's armour value (AV) sets how many times the weapon's damage lands, 0 to 3.

const FISTS := {"name": "Fists", "damage": 1, "pv": 1, "max_pv": 3}


static func penetrations(pv: int, av: int) -> int:
	return clampi(1 + floori((pv - av) / 3.0), 0, 3)


## The attacker's weapon as {name, damage, pv, max_pv}: the item it wields (looked up in
## `zone`), else its own MeleeWeapon (natural weapons, fists), else bare fists.
static func weapon(attacker: Entity, zone: Zone = null) -> Dictionary:
	var inv := attacker.get_part("Inventory") as Inventory
	var w := attacker.get_part("MeleeWeapon") as MeleeWeapon
	if zone != null and inv != null and inv.wielded != "" and zone.entities.has(inv.wielded):
		var held := (zone.entities[inv.wielded] as Entity).get_part("MeleeWeapon") as MeleeWeapon
		if held != null:
			w = held
	if w == null:
		var fists := FISTS.duplicate()
		fists["class"] = ""
		fists["rider"] = ""
		return fists
	var rider := w.rider if w.rider != "" else str(CLASS_RIDERS.get(w.weapon_class, ""))
	return {"name": w.name if w.name != "" else "Fists", "damage": w.damage, "pv": w.pv, "max_pv": w.max_pv, "class": w.weapon_class, "rider": rider}


## What a crit does with each weapon class (Caves of Qud's class riders).
const CLASS_RIDERS := {"blade": "bleed", "axe": "cleave", "cudgel": "daze", "long_blade": "pierce", "spear": "pierce"}
const RIDER_WORDS := {"bleed": "bleeds", "cleave": "cleaves armour", "daze": "dazes", "pierce": "+1 PV more"}
const BLEED_TURNS := 3


## Why a blow from attacker at victim is a crit, or "". [diff] Caves of Qud crits on a natural
## 20; ours come from conditions you can see: the victim is unaware of the attacker (it is
## not hunting them), or flanked (someone hostile to it stands on its far side).
static func crit_reason(zone: Zone, attacker: Entity, victim: Entity) -> String:
	if zone == null or attacker == null or victim == null or victim.id == zone.hero_id:
		return ""
	var brain := victim.get_part("Brain") as Brain
	if brain != null:
		var aware := false
		for g: Dictionary in brain.goals:
			if ["kill", "hunt"].has(str(g["kind"])) and str(g.get("target", "")) == attacker.id:
				aware = true
		if not aware:
			return "unaware"
	var far: Vector2i = victim.pos * 2 - attacker.pos
	for eid in zone.at(far):
		var other: Entity = zone.entities[eid]
		if other != attacker and other != victim and other.has_part("Anatomy") and zone.is_alive(other) and Factions.hostile(zone, other, victim):
			return "flanked"
	return ""


## The part a blow aimed at `part` actually lands on.
static func landing_part(victim: Entity, part: String) -> String:
	var body := (victim.get_part("Anatomy") as Anatomy).body
	return part if body.has_part(part) else body.default_target()


## Armour on a part: natural armour plus what is worn over it (looked up in `zone`), less
## any cleaving.
static func armor_value(victim: Entity, part: String, zone: Zone = null) -> int:
	var armor := victim.get_part("Armor") as Armor
	var av := armor.av_for(part) if armor != null else 0
	av += Equipment.worn_av(zone, victim, part)
	var fx := victim.get_part("Effects") as Effects
	if fx != null:
		av -= fx.count("cleaved", part)
	return maxi(0, av)


## What a blow would do, without doing it: {part, pv, av, pens, damage}.
static func preview(attacker: Entity, victim: Entity, part: String, bonus: int = 0, zone: Zone = null) -> Dictionary:
	var w := weapon(attacker, zone)
	var hit := landing_part(victim, part)
	var pv := mini(int(w["pv"]), int(w["max_pv"]))
	var crit := crit_reason(zone, attacker, victim)
	if crit != "":
		pv += 1
		if str(w["rider"]) == "pierce":
			pv += 1
	# Wake Duelist (exposed_pv tag): deeper into a creature that is open to you.
	if zone != null and attacker.id == zone.hero_id and zone.hero_data != null and ClassPowers.exposed(zone, attacker, victim):
		pv += zone.hero_data.mod(zone.db, "exposed_pv")
	var av := armor_value(victim, hit, zone)
	var pens := penetrations(pv, av)
	var damage := pens * int(w["damage"]) + (bonus if pens > 0 else 0)
	return {"part": hit, "pv": pv, "av": av, "pens": pens, "damage": damage, "crit": crit, "rider": str(w["rider"]) if crit != "" else ""}


## Strikes and applies the damage through the zone. Returns {part, pens, damage}.
static func strike(zone: Zone, attacker: Entity, victim: Entity, part: String, bonus: int) -> Dictionary:
	var p := preview(attacker, victim, part, bonus, zone)
	zone.hurt(victim, str(p["part"]), int(p["damage"]), attacker)
	if str(p["crit"]) != "" and int(p["pens"]) > 0:
		_ride(zone, attacker, victim, str(p["part"]), str(p["rider"]))
		zone.deeds.record("crit", zone.turn(), {"actor": attacker.id, "target": victim.id, "why": p["crit"], "rider": p["rider"], "part": p["part"], "credit": DeedLog.CREDIT_PLAYER if attacker.id == zone.hero_id else DeedLog.CREDIT_NONE})
	return {"part": p["part"], "pens": p["pens"], "damage": p["damage"], "crit": p["crit"]}


## A missile's blow: the weapon's PV and damage, a crit from the same shown conditions.
static func missile_preview(zone: Zone, attacker: Entity, w: MissileWeapon, victim: Entity, part: String, bonus: int) -> Dictionary:
	var hit := landing_part(victim, part)
	var pv := mini(w.pv, w.max_pv)
	var crit := crit_reason(zone, attacker, victim)
	if crit != "":
		pv += 1
	var av := armor_value(victim, hit, zone)
	var pens := penetrations(pv, av)
	var damage := pens * w.damage + (bonus if pens > 0 else 0)
	return {"part": hit, "pv": pv, "av": av, "pens": pens, "damage": damage, "crit": crit}


static func missile_strike(zone: Zone, attacker: Entity, w: MissileWeapon, victim: Entity, part: String, bonus: int) -> Dictionary:
	var p := missile_preview(zone, attacker, w, victim, part, bonus)
	zone.hurt(victim, str(p["part"]), int(p["damage"]), attacker)
	if str(p["crit"]) != "" and int(p["pens"]) > 0:
		zone.deeds.record("crit", zone.turn(), {"actor": attacker.id, "target": victim.id, "why": p["crit"], "rider": "", "part": p["part"], "credit": DeedLog.CREDIT_PLAYER if attacker.id == zone.hero_id else DeedLog.CREDIT_NONE})
	return {"part": p["part"], "pens": p["pens"], "damage": p["damage"], "crit": p["crit"]}


## A crit's class rider lands on the victim.
static func _ride(zone: Zone, attacker: Entity, victim: Entity, part: String, rider: String) -> void:
	if not zone.is_alive(victim):
		return
	match rider:
		"bleed":
			Effects.of(victim).add({"kind": "bleeding", "part": part, "turns": BLEED_TURNS, "by": attacker.id})
		"cleave":
			Effects.of(victim).add({"kind": "cleaved", "part": part})
			var limb := (victim.get_part("Anatomy") as Anatomy).body.part(part)
			if limb != null and not limb.vital and limb.hp <= 0:
				zone.sever(victim, part, attacker)
		"daze":
			Effects.of(victim).add({"kind": "dazed"})


## Plain words for a blow, e.g. "Fists: PV 1 against head AV 2: turned aside".
static func explain(zone: Zone, attacker: Entity, victim: Entity, part: String) -> String:
	var w := weapon(attacker, zone)
	var p := preview(attacker, victim, part, 0, zone)
	var result := "turned aside"
	if int(p["pens"]) > 0:
		result = "%d %s of %d damage" % [int(p["pens"]), "hit" if int(p["pens"]) == 1 else "hits", int(w["damage"])]
	var line := "%s: PV %d against %s AV %d: %s" % [w["name"], int(p["pv"]), str(p["part"]).replace("_", " "), int(p["av"]), result]
	if str(p["rider"]) == "cleave" and zone != null:
		var limb := (victim.get_part("Anatomy") as Anatomy).body.part(str(p["part"]))
		if limb != null and not limb.vital and int(p["damage"]) >= limb.hp:
			line += ". It would sever the %s" % str(Body.LIMB_WORDS.get(str(p["part"]), str(p["part"])))
	if str(p["crit"]) != "":
		var ride := str(RIDER_WORDS.get(str(p["rider"]), ""))
		line += ". Crit: %s (+1 PV%s)" % [("they are unaware of you" if str(p["crit"]) == "unaware" else "flanked"), ", " + ride if ride != "" else ""]
	return line
