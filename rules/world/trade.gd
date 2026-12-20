class_name Trade
extends RefCounted
## Buying and selling for aetherium (Caves of Qud's trade, with feeling in place of Ego).
## Buying costs ceil(value x (150 - feeling / 2) / 100), at least 1; selling pays
## floor(value x (50 + feeling / 2) / 100). Every price says why. Trading takes no time.

const CURRENCY := "aetherium"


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
	var f := Factions.feeling(zone, trader, zone.hero())
	var times := 150 - f / 2
	var price := maxi(1, ceili(float(value * times) / 100.0))
	return {"price": price, "why": "%s is worth %d; %s is %s of you (%d), so x%s." % [zone.name_of(item.id), value, zone.name_of(trader.id), Factions.attitude(zone, trader, zone.hero()), f, String.num(times / 100.0, 2)]}


static func sell_price(zone: Zone, trader: Entity, item: Entity) -> Dictionary:
	var value := _value(item)
	var f := Factions.feeling(zone, trader, zone.hero())
	var times := 50 + f / 2
	var price := maxi(0, floori(float(value * times) / 100.0))
	return {"price": price, "why": "%s is worth %d; %s is %s of you (%d), so x%s." % [zone.name_of(item.id), value, zone.name_of(trader.id), Factions.attitude(zone, trader, zone.hero()), f, String.num(times / 100.0, 2)]}


## Buys one of the trader's goods. Returns {ok, reason}.
static func buy(w: World, trader_id: String, item_id: String) -> Dictionary:
	var z := w.active
	var trader: Entity = z.entities.get(trader_id)
	if trader == null or not z.is_alive(trader):
		return {"ok": false, "reason": "they_are_dead"}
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
