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
		return FISTS.duplicate()
	return {"name": w.name if w.name != "" else "Fists", "damage": w.damage, "pv": w.pv, "max_pv": w.max_pv}


## The part a blow aimed at `part` actually lands on.
static func landing_part(victim: Entity, part: String) -> String:
	var body := (victim.get_part("Anatomy") as Anatomy).body
	return part if body.has_part(part) else body.default_target()


static func armor_value(victim: Entity, part: String) -> int:
	var armor := victim.get_part("Armor") as Armor
	return armor.av_for(part) if armor != null else 0


## What a blow would do, without doing it: {part, pv, av, pens, damage}.
static func preview(attacker: Entity, victim: Entity, part: String, bonus: int = 0, zone: Zone = null) -> Dictionary:
	var w := weapon(attacker, zone)
	var hit := landing_part(victim, part)
	var pv := mini(int(w["pv"]), int(w["max_pv"]))
	var av := armor_value(victim, hit)
	var pens := penetrations(pv, av)
	var damage := pens * int(w["damage"]) + (bonus if pens > 0 else 0)
	return {"part": hit, "pv": pv, "av": av, "pens": pens, "damage": damage}


## Strikes and applies the damage through the zone. Returns {part, pens, damage}.
static func strike(zone: Zone, attacker: Entity, victim: Entity, part: String, bonus: int) -> Dictionary:
	var p := preview(attacker, victim, part, bonus, zone)
	zone.hurt(victim, str(p["part"]), int(p["damage"]), attacker)
	return {"part": p["part"], "pens": p["pens"], "damage": p["damage"]}


## Plain words for a blow, e.g. "Fists: PV 1 against head AV 2: turned aside".
static func explain(zone: Zone, attacker: Entity, victim: Entity, part: String) -> String:
	var w := weapon(attacker, zone)
	var p := preview(attacker, victim, part, 0, zone)
	var result := "turned aside"
	if int(p["pens"]) > 0:
		result = "%d %s of %d damage" % [int(p["pens"]), "hit" if int(p["pens"]) == 1 else "hits", int(w["damage"])]
	return "%s: PV %d against %s AV %d: %s" % [w["name"], int(p["pv"]), str(p["part"]).replace("_", " "), int(p["av"]), result]
