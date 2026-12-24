class_name Healing
extends RefCounted
## Caves of Qud's natural regeneration (wiki: (20 + 2 x (Willpower mod + Toughness mod)) / 100 HP a
## turn; taking damage stops it for 5 turns). Ruairi, 2026-12-24: healing follows Qud, outside of
## battle, at a rate that varies. Our Toughness is Constitution and our Willpower Regeneration; their
## modifiers are how far each stands from the starting 4. Progress builds up in hundredths; each whole
## point goes to the most hurt part that isn't bleeding or crippled. A crippled part (at 0) comes back
## slowly, about a day of calm at the base rate (Ruairi, 2026-12-24, on the card), at 1 point and
## with a scar, unless an infirmary's worker mends it first (Hub). No dice.

const BASE := 20  # hundredths of a point a turn
const PER_POINT := 2
const SLOWEST := 5
const CALM_TURNS := 5  # turns after being hurt before regeneration starts again
const WHOLE := 100
const MEND := Zone.TURNS_PER_DAY * BASE  # hundredths a crippled part needs: a day at the base rate


## Hundredths of a point a turn for `e`.
static func rate(zone: Zone, e: Entity) -> int:
	var mods := 0
	if e.id == zone.hero_id and zone.hero_data != null:
		mods = int(zone.hero_data.attrs.get("con", Attributes.START)) - Attributes.START + int(zone.hero_data.attrs.get("reg", Attributes.START)) - Attributes.START
	var r := maxi(SLOWEST, BASE + PER_POINT * mods)  # near a building that heals (an infirmary), doubled
	return r * 2 if _near_infirmary(zone, e) else r


## Something hostile to `e` stands in its sight: no regeneration.
static func in_battle(zone: Zone, e: Entity) -> bool:
	return foe_in_sight(zone, e) != ""


## The first actor hostile to `e` within sight of it, or "".
static func foe_in_sight(zone: Zone, e: Entity) -> String:
	for eid in zone.actors():
		var other: Entity = zone.entities[eid]
		if other != e and Factions.hostile(zone, other, e) and TileGrid.distance(other.pos, e.pos) <= Zone.SIGHT_RADIUS and zone.grid.can_see(e.pos, other.pos):
			return eid
	return ""


## `turns` turns pass for every body in the zone.
static func tick(zone: Zone, turns: int) -> void:
	if turns <= 0:
		return
	var ids := PackedStringArray(zone.entities.keys())
	ids.sort()
	for eid in ids:
		var e: Entity = zone.entities.get(eid)
		var anatomy := e.get_part("Anatomy") as Anatomy if e != null else null
		if anatomy == null or e.pos == Zone.CARRIED or not zone.is_alive(e):
			continue
		var calm := mini(turns, zone.turn() - anatomy.hurt_turn - CALM_TURNS)
		if calm <= 0 or in_battle(zone, e):
			continue
		var crippled := _first_crippled(e, anatomy.body)
		if crippled == null:
			anatomy.mend = 0
		else:
			anatomy.mend += rate(zone, e) * calm
			if anatomy.mend >= MEND:
				anatomy.mend = 0
				_mend(crippled, true)
				crippled.hp = 1
		anatomy.regen += rate(zone, e) * calm
		while anatomy.regen >= WHOLE:
			var part := _most_hurt(e, anatomy.body)
			if part == null:
				anatomy.regen = 0
				break
			part.hp += 1
			anatomy.regen -= WHOLE
			if part.hp >= part.max_hp and part.wounds.has(CriticalCondition.WOUND):
				part.wounds.remove_at(part.wounds.find(CriticalCondition.WOUND))


## Turns of calm until `e` has regenerated every point it can, at its rate now.
static func turns_to_heal(zone: Zone, e: Entity) -> int:
	var anatomy := e.get_part("Anatomy") as Anatomy
	if anatomy == null:
		return 0
	var points := 0
	var crippled := 0
	for part: BodyPart in anatomy.body.parts.values():
		if not _bleeding(e, part.id):
			points += maxi(0, part.max_hp - maxi(part.hp, 1))
			crippled += 1 if part.is_crippled() else 0
	var wait := maxi(0, anatomy.hurt_turn + CALM_TURNS - zone.turn())
	var r := float(rate(zone, e))
	# Crippled parts mend in their own pool, alongside the rest; take the longer of the two.
	return wait + ceili(maxf(maxf(0.0, points * WHOLE - anatomy.regen), maxf(0.0, crippled * MEND - anatomy.mend)) / r)


## The part with the lowest share of its maximum that can heal, in body order on a tie; or null.
## The first crippled part that isn't bleeding, in body order, or null.
static func _first_crippled(e: Entity, body: Body) -> BodyPart:
	for part: BodyPart in body.parts.values():
		if part.is_crippled() and not _bleeding(e, part.id):
			return part
	return null


static func _most_hurt(e: Entity, body: Body) -> BodyPart:
	var best: BodyPart = null
	for part: BodyPart in body.parts.values():
		if part.hp >= part.max_hp or part.is_crippled() or _bleeding(e, part.id):
			continue
		if best == null or float(part.hp) / part.max_hp < float(best.hp) / best.max_hp:
			best = part
	return best


## A crippled part comes back: no longer crippled, with a scar if nobody tended it.
static func _mend(part: BodyPart, scarred: bool) -> void:
	if part.wounds.has("crippled"):
		part.wounds.remove_at(part.wounds.find("crippled"))
	if scarred and not part.wounds.has("scar"):
		part.wounds.append("scar")


static func _bleeding(e: Entity, part_id: String) -> bool:
	var fx := e.get_part("Effects") as Effects
	if fx == null:
		return false
	for f: Dictionary in fx.list:
		if str(f.get("kind", "")) == "bleeding" and str(f.get("part", "")) == part_id:
			return true
	return false


static func _near_infirmary(zone: Zone, e: Entity) -> bool:
	for b in Buildings.every(zone):
		var def := Buildings.def_of(zone, b)
		if def != null and def.heals != "" and Buildings.distance_to(zone, b, e.pos) <= def.heal_reach:
			return true
	return false
