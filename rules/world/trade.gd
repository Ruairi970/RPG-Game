class_name Trade
extends RefCounted
## Buying and selling for aetherium: Caves of Qud's trade on our scale. Presence is your
## Ethera plus your standing band with the trader's faction (liked +1, loved +3, disliked -1,
## hated -3). The multiplier is 0.20 + 0.04 x presence, kept between 0.05 and 0.95; buying
## costs ceil(value / multiplier), at least 1, and selling pays floor(value x multiplier).
## Feeling decides only whether they trade at all. Every price says why. Trading takes no time.

const CURRENCY := "aetherium"
const BASE_PERCENT := 20
const PERCENT_PER_PRESENCE := 4
const MIN_PERCENT := 5
const MAX_PERCENT := 95
const HATE_FEELING := -50  # at or below this they will not trade, even if they won't fight
const DAWN_MINUTE := 6 * 60
## Standing bands: at or past each threshold, presence moves by the amount.
const BANDS := [
	{"at": 600, "add": 3, "word": "loved"},
	{"at": 250, "add": 1, "word": "liked"},
	{"at": -600, "add": -3, "word": "hated"},
	{"at": -250, "add": -1, "word": "disliked"},
]


## How much aetherium someone carries.
static func aetherium(zone: Zone, holder: Entity) -> int:
	var pouch := _pouch(zone, holder)
	return (pouch.get_part("Stack") as Stack).count if pouch != null else 0


## Adds (or, with a negative amount, takes) aetherium; an empty pouch is gone.
static func add_aetherium(zone: Zone, holder: Entity, amount: int) -> void:
	var pouch := _pouch(zone, holder)
	if pouch == null:
		if amount <= 0:
			return
		var pouch_id := "%s_%s" % [CURRENCY, holder.id]
		var n := 2
		while zone.entities.has(pouch_id):  # their old pouch may be in someone else's hands
			pouch_id = "%s_%s_%d" % [CURRENCY, holder.id, n]
			n += 1
		pouch = zone.db.blueprints.spawn(CURRENCY, pouch_id)
		(pouch.get_part("Stack") as Stack).count = 0
		zone.give(holder, pouch)
	var stack := pouch.get_part("Stack") as Stack
	stack.count += amount
	if stack.count <= 0:
		var inv := holder.get_part("Inventory") as Inventory
		inv.items.remove_at(inv.items.find(pouch.id))
		zone.entities.erase(pouch.id)


## What a trader sells: things they carry with a worth, other than aetherium and what they wield.
static func goods(zone: Zone, trader: Entity) -> PackedStringArray:
	return _tradeable(zone, trader)


## What you could sell: things you carry with a worth, other than aetherium.
static func sellables(zone: Zone, hero: Entity) -> PackedStringArray:
	return _tradeable(zone, hero)


static func buy_price(zone: Zone, trader: Entity, item: Entity) -> Dictionary:
	var value := _value(item)
	var p := presence(zone, trader)
	var pct := int(p["percent"])
	var price := maxi(1, ceili(float(value * 100) / float(pct)))
	return {"price": price, "why": "%s is worth %d; %s, so you pay %d / %s." % [zone.name_of(item.id), value, p["why"], value, _times(pct)]}


static func sell_price(zone: Zone, trader: Entity, item: Entity) -> Dictionary:
	var value := _value(item)
	var p := presence(zone, trader)
	var pct := int(p["percent"])
	var price := maxi(0, (value * pct) / 100)
	return {"price": price, "why": "%s is worth %d; %s, so they pay %d x %s." % [zone.name_of(item.id), value, p["why"], value, _times(pct)]}


## Your presence with a trader: {presence, percent, why}.
static func presence(zone: Zone, trader: Entity) -> Dictionary:
	var eth := 0
	var standing := 0
	if zone.hero_data != null:
		eth = int(zone.hero_data.attrs.get("eth", 0))
	var parts := PackedStringArray(["Ethera %d" % eth])
	var faction := Factions.faction_of(zone, trader)
	var rep := zone.hero_data.reputation_with(faction) if zone.hero_data != null else 0
	for band: Dictionary in BANDS:
		var at := int(band["at"])
		if (at > 0 and rep >= at) or (at < 0 and rep <= at):
			standing = int(band["add"])
			parts.append("%s by the %s %+d" % [band["word"], Factions.NAMES.get(faction, faction.capitalize()), standing])
			break
	var total := eth + standing
	var pct := clampi(BASE_PERCENT + PERCENT_PER_PRESENCE * total, MIN_PERCENT, MAX_PERCENT)
	return {"presence": total, "percent": pct, "why": "your presence is %d (%s)" % [total, ", ".join(parts)]}


## Whether they will trade with you: not while hostile, nor while they hate you.
static func will_trade(zone: Zone, trader: Entity) -> bool:
	var h := zone.hero()
	if h == null:
		return false
	return not Factions.hostile(zone, trader, h) and Factions.feeling(zone, trader, h) > HATE_FEELING


## Gives a merchant their goods and remembers them as the stock they restock each dawn.
static func stock(zone: Zone, trader: Entity, goods_list: PackedStringArray) -> void:
	var m := trader.get_part("Merchant") as Merchant
	if m == null:
		m = PartRegistry.create("Merchant") as Merchant
		m.restocked = dawn(zone)
		trader.add_part(m)
	for good in goods_list:
		zone.give(trader, zone.db.blueprints.spawn(good, _fresh_id(zone, good, trader)))
		m.stock.append(good)


## Days since the first 06:00 (so -1 before it).
static func dawn(zone: Zone) -> int:
	return floori(float(zone.now / Zone.TICKS_PER_TURN - DAWN_MINUTE) / float(Zone.TURNS_PER_DAY))


## Each living merchant who hasn't since the last dawn tops their stock back up.
static func restock(zone: Zone) -> void:
	var today := dawn(zone)
	for eid: String in zone.entities.keys():
		var e: Entity = zone.entities[eid]
		var m := e.get_part("Merchant") as Merchant
		if m == null or m.restocked >= today or not zone.is_alive(e):
			continue
		m.restocked = today
		var want := {}
		for good in m.stock:
			want[good] = int(want.get(good, 0)) + 1
		for item_id in (e.get_part("Inventory") as Inventory).items:
			var item: Entity = zone.entities.get(item_id)
			if item != null and want.has(item.blueprint):
				want[item.blueprint] = int(want[item.blueprint]) - 1
		for good: String in want:
			for i in range(int(want[good])):
				zone.give(e, zone.db.blueprints.spawn(good, _fresh_id(zone, good, e)))


static func _fresh_id(zone: Zone, good: String, holder: Entity) -> String:
	var n := 0
	while zone.entities.has("%s_%s_%d" % [good, holder.id, n]):
		n += 1
	return "%s_%s_%d" % [good, holder.id, n]


static func _times(pct: int) -> String:
	return "0.%02d" % pct if pct < 100 else "1.00"


## Buys one of the trader's goods. Returns {ok, reason}.
static func buy(w: World, trader_id: String, item_id: String) -> Dictionary:
	var z := w.active
	var trader: Entity = z.entities.get(trader_id)
	if trader == null or not z.is_alive(trader):
		return {"ok": false, "reason": "they_are_dead"}
	if not will_trade(z, trader):
		return {"ok": false, "reason": "will_not_trade"}
	if not goods(z, trader).has(item_id):
		return {"ok": false, "reason": "not_for_sale"}
	var item: Entity = z.entities[item_id]
	var price := int(buy_price(z, trader, item)["price"])
	if aetherium(z, z.hero()) < price:
		return {"ok": false, "reason": "not_enough_aetherium"}
	_move(z, trader, z.hero(), item_id)
	add_aetherium(z, z.hero(), -price)
	add_aetherium(z, trader, price)
	z.deeds.record("bought", z.turn(), {"actor": z.hero_id, "target": trader_id, "item": item.blueprint, "price": price, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	return {"ok": true, "reason": ""}


## Sells something you carry (unwielding it first). Returns {ok, reason}.
static func sell(w: World, trader_id: String, item_id: String) -> Dictionary:
	var z := w.active
	var trader: Entity = z.entities.get(trader_id)
	if trader == null or not z.is_alive(trader):
		return {"ok": false, "reason": "they_are_dead"}
	if not will_trade(z, trader):
		return {"ok": false, "reason": "will_not_trade"}
	if not sellables(z, z.hero()).has(item_id):
		return {"ok": false, "reason": "not_carried"}
	var item: Entity = z.entities[item_id]
	var price := int(sell_price(z, trader, item)["price"])
	if aetherium(z, trader) < price:
		return {"ok": false, "reason": "they_cannot_afford_it"}
	_move(z, z.hero(), trader, item_id)
	add_aetherium(z, trader, -price)
	add_aetherium(z, z.hero(), price)
	z.deeds.record("sold", z.turn(), {"actor": z.hero_id, "target": trader_id, "item": item.blueprint, "price": price, "credit": DeedLog.CREDIT_PLAYER, "intent": "deliberate"})
	return {"ok": true, "reason": ""}


static func _move(z: Zone, from: Entity, to: Entity, item_id: String) -> void:
	var inv := from.get_part("Inventory") as Inventory
	if inv.wielded == item_id:
		inv.wielded = ""
	inv.items.remove_at(inv.items.find(item_id))
	(to.get_part("Inventory") as Inventory).items.append(item_id)


static func _tradeable(zone: Zone, holder: Entity) -> PackedStringArray:
	var out := PackedStringArray()
	var inv := holder.get_part("Inventory") as Inventory
	if inv == null:
		return out
	for item_id in inv.items:
		var item: Entity = zone.entities.get(item_id)
		if item == null or item.blueprint == CURRENCY or not item.has_part("Commerce"):
			continue
		if holder.id != zone.hero_id and inv.wielded == item_id:
			continue
		out.append(item_id)
	return out


static func _pouch(zone: Zone, holder: Entity) -> Entity:
	var inv := holder.get_part("Inventory") as Inventory
	if inv == null:
		return null
	for item_id in inv.items:
		var item: Entity = zone.entities.get(item_id)
		if item != null and item.blueprint == CURRENCY:
			return item
	return null


static func _value(item: Entity) -> int:
	var c := item.get_part("Commerce") as Commerce
	return c.value if c != null else 0
