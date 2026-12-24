class_name Rest
extends RefCounted
## Sleeping anywhere, as in Caves of Qud (Ruairi 2026-12-24): time passes until you are healed, or
## until dawn when nothing needs healing, at most a day. You wake when something hostile comes
## into sight or you are hurt. You can't fall asleep with anything hostile in sight. With nothing in
## the zone hostile to you, the time passes as a frozen zone's does (Qud fast-forwards); otherwise a
## turn at a time, so whatever comes can wake you.

const LONGEST := Zone.TURNS_PER_DAY  # turns: a day at most, so an unhurt sleep always reaches dawn
const DAWN := 6 * 60
const NOON := 12 * 60


## Why `who` can't sleep now, or "".
## Unhurt, you can't sleep the morning away (the play-through slept 24 hours from 06:00).
static func refusal(zone: Zone, who: Entity) -> String:
	if Healing.in_battle(zone, who):
		return "hostile_in_sight"
	if Fire.is_burning(who):
		return "on_fire"
	if not needs_healing(zone, who) and zone.minute_of_day() >= DAWN and zone.minute_of_day() < NOON:
		return "rested"
	return ""


static func _anything_hostile(zone: Zone, who: Entity) -> bool:
	for eid in zone.actors():
		var other: Entity = zone.entities[eid]
		if other != who and Factions.hostile(zone, other, who):
			return true
	return false


## Whether any part of `who` can still regenerate.
static func needs_healing(zone: Zone, who: Entity) -> bool:
	var anatomy := who.get_part("Anatomy") as Anatomy
	return anatomy != null and (Healing._most_hurt(who, anatomy.body) != null or Healing._first_crippled(who, anatomy.body) != null)


## Sleeps the hero. {ok, reason, turns, woke}: woke is "healed", "dawn", "hostile_in_sight", "hurt"
## or "long_enough".
static func sleep(zone: Zone) -> Dictionary:
	var h := zone.hero()
	var why := refusal(zone, h)
	if why != "":
		return {"ok": false, "reason": why, "turns": 0, "woke": "", "by": ""}
	var anatomy := h.get_part("Anatomy") as Anatomy
	var healing := needs_healing(zone, h)
	var start := zone.turn()
	var hurt := anatomy.hurt_turn
	var woke := "long_enough"
	var by := ""
	while zone.turn() - start < LONGEST:
		if _anything_hostile(zone, h) or not zone.heat.is_empty():
			zone.act({"type": "wait"})
		else:
			var step := LONGEST - (zone.turn() - start)
			if healing:
				step = mini(step, maxi(1, Healing.turns_to_heal(zone, h)))
			else:
				step = mini(step, posmod(DAWN - zone.minute_of_day(), Zone.TURNS_PER_DAY))
			zone.catch_up(zone.now + maxi(1, step) * Zone.TICKS_PER_TURN)
			zone.next_at[h.id] = zone.now
		if zone.hero() == null or not zone.is_alive(h) or anatomy.hurt_turn != hurt:
			woke = "hurt"
			break
		if Healing.in_battle(zone, h):
			woke = "hostile_in_sight"
			by = Healing.foe_in_sight(zone, h)
			break
		if healing and not needs_healing(zone, h):
			woke = "healed"
			break
		if not healing and zone.minute_of_day() == DAWN:
			woke = "dawn"
			break
	var turns := zone.turn() - start
	zone.deeds.record("slept", zone.turn(), {"actor": h.id, "turns": turns, "woke": woke, "by": by, "credit": DeedLog.CREDIT_PLAYER})
	return {"ok": true, "reason": "", "turns": turns, "woke": woke, "by": by}
