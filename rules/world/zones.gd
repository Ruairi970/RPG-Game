class_name Zones
extends RefCounted
## Hand-built zones. Layout letters place things (MARKERS) or name spots a schedule uses
## (PLACES); see TileGrid for the terrain symbols. Every person here is invented.

const LAYOUTS := {
	# Ballycastle harbour on the mainland, the morning the System came: the marina slip runs
	# out into the Sound with the currach tied at its end, the ferry terminal stands empty
	# behind the harbour wall, and two rail hounds prowl it. Maren is shut in the ticket office.
	"ballycastle_harbour": [
		"%%%%%%..%%%%%%%%%%%%%%%%%%%%%%%%",
		"%%%%%%c.%%%%%%%%%%%%%%%%%%%%%%%%",
		"%%%%%%..%%%%%%%%%%%%%%%%%%%%%%%%",
		"%%%%%%..%%%%%%%%%%%%%%%%%%%%%%%%",
		"#.......====================....",
		"#...............................",
		"#...............................",
		"#....######.........h...........",
		"#....#m...#.....................",
		"#....#....#........h............",
		"#....#....#.....................",
		"#....###.##.....................",
		"#...............................",
		"#...........::..................",
		"#..H........::...........####...",
		"#........................#..#...",
		"#........................##.#...",
		"#...............................",
		"#...............................",
		"################################",
	],
	# Ballycastle seafront: the beach road, the promenade wall and two rows of overgrown
	# houses and shops. The way inland is blocked for now.
	"ballycastle_seafront": [
		"%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%",
		"%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%",
		"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
		"................................",
		"................................",
		"=====..==========..=============",
		"................................",
		"..####..####..####..####..####..",
		"..#..#..#..#..#..#..#..#..#..#..",
		"..##.#..##.#..##.#..##.#..##.#..",
		"................................",
		"......::........::.......::.....",
		"................................",
		"..####..####........####..####..",
		"..#..#..#..#........#..#..#..#..",
		"..##.#..##.#........##.#..##.#..",
		"................................",
		"................................",
		"................................",
		"################################",
	],
	# Church Bay on Rathlin: cottages above the harbour wall, a slip running into the sea,
	# sheep fields to the north-east, and Siobhán's Boathouse at the east end of the harbour.
	# Cathal mends nets on the slip in the mornings. Brockley is west, the East Lighthouse east.
	"church_bay": [
		"................................",
		"................................",
		"%%..####..####..####........r...",
		"%%..#..#..#..#..#..#............",
		"%%..##.#..##.#..##.#......::....",
		"%%.........................::...",
		"%%..............................",
		"%%..............................",
		"%%..####..####..####............",
		"%%..#..#..#..#..#..#............",
		"%%..##.#..##.#..##.#............",
		"%%....i.........................",
		"%%...........3......::.....####.",
		"%%............2............#..#.",
		"%%..........===========....##.#.",
		"%%........o..................b..",
		"%%....H.........................",
		"%%%%%%.1%%%%%%%%%%%%%%%%%%%%%%%%",
		"%%%%%%..%%%%%%%%%%%%%%%%%%%%%%%%",
		"%%%%%%..%%%%%%%%%%%%%%%%%%%%%%%%",
	],
	# Brockley, in the west of the island: the old stone-axe working site on the uplands,
	# where the System's energy pools. A ring of old field walls stands round the heart,
	# and its newly woken warden stands beside it. Scree and cliffs fall away to the west.
	"brockley": [
		"##########::....................",
		"########::......................",
		"######::........................",
		"#####::.....::..................",
		"####::.....::::.................",
		"####:.......::.......=.=........",
		"###::.............==.....==.....",
		"###:.............=.....w...=....",
		"##::.............=....Y....=....",
		"##:..............=.........=....",
		"##::..............==.....==.....",
		"###:.................=.=........",
		"###::...........................",
		"####:...x.......................",
		"####::..........................",
		"#####::.........................",
		"######::::......................",
		"########::::....................",
		"##########::::::................",
		"############::::::::::::::::....",
	],
	# A flooded tram platform on the mainland: two fast hounds that go for the legs.
	"platform": [
		"##############",
		"#....:.......#",
		"#.H......=...#",
		"#....~~......#",
		"#.....~~...h.#",
		"#..::......h.#",
		"##############",
	],
	# The East Lighthouse on Rathlin's eastern tip: the lighthouse on the cliffs, its old
	# foghorn in the yard, and a System-swollen seal bull, slow and heavy, that hunts sound.
	# The foghorn can still be sounded to pull it away. Niamh is kept inside the lighthouse.
	# Tide pools lie beside the bull's rocks (Q6): water carries a storm glass's bolt.
	"east_light": [
		"%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%",
		"%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%",
		"%%%%%%%%%%%%%%%%%%%%::::::%%%%%%",
		"..............:::::::.....::%%%%",
		"...........................::%%%",
		"..................######....:%%%",
		"..................#..n.#....:%%%",
		"..................#....#....:%%%",
		"..................##.###....:%%%",
		"...................f........:%%%",
		"............................:%%%",
		"...........................::%%%",
		"..................s~~~.....:%%%%",
		"..............::~~~~~......:%%%%",
		".............................%%%",
		"..........::.................%%%",
		"..........................::%%%%",
		"%%%%.....................::%%%%%",
		"%%%%%%%%::::::::%%%%%%%%%%%%%%%%",
		"%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%",
	],
}

## The milestone the zone tables below are written for; saved zones older than it are upgraded.
const BUILT_FOR := 8
const MARKERS := {
	"H": "survivor", "h": "rail_hound", "s": "seal_bull", "f": "foghorn",
	"i": "islander", "r": "system_ram", "o": "rock", "c": "currach", "b": "islander",
	"m": "mainlander", "n": "islander", "w": "stone_warden", "Y": "heart_stone", "x": "axe_mark",
}
## Spots that schedules use; they are floor.
const PLACES := {"1": "the slip", "2": "the harbour wall", "3": "the green above the harbour"}
## Which zone lies past each open edge. Walking off an edge with no neighbour is blocked.
const EDGES := {
	"ballycastle_harbour": {"east": "ballycastle_seafront"},
	"ballycastle_seafront": {"west": "ballycastle_harbour"},
	"church_bay": {"west": "brockley", "east": "east_light"},
	"brockley": {"east": "church_bay"},
	"east_light": {"west": "church_bay"},
}
## The world map: each place's name, the land it is on and its terrain. Travel goes along
## the edges between places you have been, on the same land.
const MAP := {
	"ballycastle_harbour": {"name": "Ballycastle harbour", "land": "mainland", "terrain": "road"},
	"ballycastle_seafront": {"name": "Ballycastle seafront", "land": "mainland", "terrain": "road"},
	"church_bay": {"name": "Church Bay", "land": "Rathlin", "terrain": "grass"},
	"brockley": {"name": "Brockley", "land": "Rathlin", "terrain": "moor"},
	"east_light": {"name": "the East Lighthouse", "land": "Rathlin", "terrain": "cliff"},
}
## Turns to pass into a place on the map, by its terrain (Qud's world map travel).
const TERRAIN_TURNS := {"road": 20, "grass": 30, "moor": 40, "cliff": 60}
## Rowing across the Sound: from a slip to the other side's slip, in turns.
const CROSSINGS := {
	"ballycastle_harbour": {"to": "church_bay", "turns": 90},
	"church_bay": {"to": "ballycastle_harbour", "turns": 90},
}
## Where a boat lies at each slip.
const MOORINGS := {"ballycastle_harbour": Vector2i(6, 1), "church_bay": Vector2i(7, 19)}
## Hidden things, by zone (Q5): found by walking past them with Dexterity + Ethera at least
## their difficulty, by searching (+2), or by learning the secret that names them.
const HIDDEN := {
	# Siobhán's tool cache under the loose board inside the Boathouse door.
	"church_bay": [{"blueprint": "hatchet", "id": "boathouse_cache", "at": Vector2i(29, 13), "difficulty": 11, "secret": "boathouse_cache"}],
	# A shop cellar on the seafront that a careful walker notices.
	"ballycastle_seafront": [{"blueprint": "cellar_hatch", "id": "cellar_hatch", "at": Vector2i(3, 8), "difficulty": 8}],
	# A storm glass on the lighthouse store's back shelf, behind the paraffin (Q6).
	"east_light": [{"blueprint": "storm_glass", "id": "lighthouse_storm_glass", "at": Vector2i(22, 7), "difficulty": 10, "since": 6}],
}
## Heavy things to take apart where they lie (Q7): timber, cloth and scrap for building.
const SALVAGE := {
	# Driftwood the tide left on the shore below the cottages, and a mast down on the slip.
	"church_bay": [
		{"blueprint": "driftwood", "id": "church_bay_driftwood", "at": Vector2i(10, 16), "since": 7},
		{"blueprint": "fallen_mast", "id": "church_bay_mast", "at": Vector2i(20, 16), "since": 7},
		{"blueprint": "driftwood", "id": "church_bay_driftwood_2", "at": Vector2i(4, 6), "since": 7},
	],
	# Old fence the System's growth pushed over, south of the heart's ring; driftwood blown up
	# from the west shore; a tumbled byre on the east side.
	"brockley": [
		{"blueprint": "broken_fence", "id": "brockley_fence", "at": Vector2i(12, 14), "since": 7},
		{"blueprint": "driftwood", "id": "brockley_driftwood", "at": Vector2i(6, 16), "since": 7},
		{"blueprint": "tumbled_byre", "id": "brockley_byre", "at": Vector2i(28, 14), "since": 7},
		{"blueprint": "broken_fence", "id": "brockley_fence_2", "at": Vector2i(9, 17), "since": 7},
	],
	# A small boat holed on the rocks of the south shore, and a field gate rusted off its hinges.
	"east_light": [
		{"blueprint": "stove_in_boat", "id": "east_light_boat", "at": Vector2i(3, 16), "since": 7},
		{"blueprint": "rusted_gate", "id": "east_light_gate", "at": Vector2i(24, 14), "since": 7},
		{"blueprint": "driftwood", "id": "east_light_driftwood", "at": Vector2i(10, 12), "since": 7},
		{"blueprint": "fallen_mast", "id": "east_light_mast", "at": Vector2i(14, 14), "since": 7},
	],
}
## Things that came through from the generated past (histories, after Q7): carved standing stones,
## each speaking for one people of the history (slot, counted round them), and the place the
## history's relic lies hidden (World dresses it as the relic).
const LORE := {
	"brockley": [
		{"blueprint": "old_carving", "id": "brockley_carving", "at": Vector2i(26, 2), "slot": 0, "since": 8},
		{"blueprint": "old_carving", "id": "brockley_carving_2", "at": Vector2i(6, 8), "slot": 1, "since": 8},
	],
	"church_bay": [{"blueprint": "old_carving", "id": "church_bay_carving", "at": Vector2i(24, 1), "slot": 2, "since": 8}],
	"east_light": [
		{"blueprint": "old_carving", "id": "east_light_carving", "at": Vector2i(10, 4), "slot": 3, "since": 8},
		{"blueprint": "relic_cache", "id": "east_light_relic", "at": Vector2i(6, 15), "difficulty": 8, "since": 8},
	],
	"ballycastle_seafront": [{"blueprint": "old_carving", "id": "seafront_carving", "at": Vector2i(16, 17), "slot": 4, "since": 8}],
}
## Chests (Q6): where they stand, who owns them, and what is in them. "since" is the milestone a
## thing first appeared in, so a zone saved before it gains it on load (see upgrade).
const CONTAINERS := {
	# Siobhán's chest in the Boathouse, beside her tool cache; her quarry pick breaks stone.
	"church_bay": [{"id": "boathouse_chest", "at": Vector2i(28, 13), "owner": "siobhan", "items": ["rope", "lamp_oil_flask", "pick"], "since": 6}],
	# The lighthouse store: paraffin for the lamp that no longer lights, and spare torches.
	"east_light": [{"id": "lighthouse_store", "at": Vector2i(19, 6), "owner": "niamh", "items": ["lamp_oil_flask", "lamp_oil_flask", "torch"], "since": 6}],
}
## Entity ids for named people, by zone and marker.
## A list names each of several things from one marker, in reading order.
const NAMED := {
	"church_bay": {"i": "cathal", "b": "siobhan"},
	"ballycastle_harbour": {"h": ["terminal_hound", "marina_hound"], "m": "maren"},
	"east_light": {"n": "niamh"},
}
## The people, all invented: name, description, conversation, and what they carry to trade.
const PEOPLE := {
	"cathal": {"name": "Cathal", "text": "Cathal, who mends nets on the slip most mornings and knows every rock in the bay.", "conversation": "cathal", "teaches": "throwing", "recipe": "torch", "lore": true},
	"siobhan": {"name": "Siobhán", "text": "Siobhán, who ran the Boathouse for visitors and now trades what is useful.", "conversation": "siobhan", "secret_id": "boathouse_cache", "secret_text": "Siobhán keeps a cache of tools under the Boathouse floor: the loose board by the door.", "goods": ["spear", "sling_stone", "sling_stone"], "aetherium": 20},
	"maren": {"name": "Maren", "text": "Maren, a ferry mechanic, shut in the harbour ticket office when the rail hounds came.", "conversation": "maren", "teaches": "mechanics"},
	"niamh": {"name": "Niamh", "text": "Niamh, the lighthouse keeper's assistant, kept inside by the seal bull.", "conversation": "niamh", "teaches": "first_aid", "lore": true, "secret_id": "seal_bull_ears", "secret_text": "The seal bull hunts by sound and barely sees: a noise across the yard draws it off the lighthouse door."},
}
## Where and when a new game starts: Ballycastle harbour at 07:50, the morning the System came.
const START_ZONE := "ballycastle_harbour"
const START_MINUTE := 7 * 60 + 50
## The System's first gift: a pouch of aetherium.
const START_AETHERIUM := 20  # Q5: a spear costs 17 at Ethera 4
## The introduction ("The light over Rathlin"): the steps the world marks as you go.
const INTRO_QUEST := "light_over_rathlin"
const INTRO_STEPS := {"row": "cross_the_sound", "enter:brockley": "reach_brockley", "claim": "claim_heart"}
## What every survivor carries in, whatever their archetype; the archetype adds its own kit
## (Caves of Qud's calling equipment, Ruairi 2026-12-20 17:29).
const BASE_KIT := ["torch", "waterskin"]


## The kit as blueprint ids: [held or worn...] and [carried...], from the archetype and the base.
static func kit_of(archetype_id: String, db: ContentDB) -> Dictionary:
	var equipped := PackedStringArray()
	var carried := PackedStringArray()
	var opt: CreationOption = db.options.get(archetype_id)
	if opt != null:
		equipped = opt.equipped.duplicate()
		for entry: String in opt.gear:
			var bits := entry.split(":")
			for n in range(int(bits[1]) if bits.size() > 1 else 1):
				carried.append(bits[0])
	for bp_id: String in BASE_KIT:
		carried.append(bp_id)
	return {"equipped": equipped, "carried": carried}


## Gives the hero their kit: a held weapon is wielded, wearables are worn, the rest is packed.
static func give_kit(z: Zone, h: Entity, hero: Hero, db: ContentDB) -> void:
	var kit := kit_of(hero.archetype_id, db)
	var inv := h.get_part("Inventory") as Inventory
	var i := 0
	for bp_id: String in kit["equipped"] + kit["carried"]:
		var item := db.blueprints.spawn(bp_id, "kit_%s_%d" % [bp_id, i])
		i += 1
		z.give(h, item)
		if i > (kit["equipped"] as PackedStringArray).size():
			continue
		if item.has_part("Wearable"):
			Equipment.wear(z, h, item.id)
		elif inv.wielded == "" and (item.has_part("MeleeWeapon") or item.has_part("MissileWeapon")):
			inv.wielded = item.id


## The kit in words for the creation summary: "Hatchet (held), Leather apron (worn), 2 scrap iron".
static func kit_words(archetype_id: String, db: ContentDB) -> String:
	var kit := kit_of(archetype_id, db)
	var words := PackedStringArray()
	for bp_id: String in kit["equipped"]:
		var def: BlueprintDef = db.blueprints.defs[bp_id]
		var worn := false
		for p: Dictionary in def.parts:
			worn = worn or str(p["type"]) == "Wearable"
		words.append("%s (%s)" % [def.display_name, "worn" if worn else "held"])
	var counts := {}
	for bp_id: String in kit["carried"]:
		counts[bp_id] = int(counts.get(bp_id, 0)) + 1
	for bp_id: String in counts:
		var item_name := (db.blueprints.defs[bp_id] as BlueprintDef).display_name.to_lower()
		words.append(item_name if int(counts[bp_id]) == 1 else "%d %s" % [counts[bp_id], item_name + ("s" if not item_name.ends_with("s") and bp_id != "scrap_iron" else "")])
	return ", ".join(words)


static func ids() -> PackedStringArray:
	return PackedStringArray(LAYOUTS.keys())


## A zone with the hero standing on its H marker (or the nearest free tile), carrying the kit.
static func build(zone_id: String, hero: Hero, db: ContentDB, start_minute := 480) -> Zone:
	var z := Zone.new()
	z.id = zone_id
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(LAYOUTS[zone_id]))
	z.now = start_minute * Zone.TICKS_PER_TURN
	z.deeds = DeedLog.new(zone_id)
	var h := Zone.hero_entity(hero, db)
	z.hero_data = hero
	var start: Vector2i = z.grid.markers["H"][0] if z.grid.markers.has("H") else Vector2i(z.grid.width / 2, z.grid.height / 2)
	h.pos = Vector2i(-1, -1)
	z.add(h, z.place_near(h, start), true)
	give_kit(z, h, hero, db)
	Trade.add_aetherium(z, h, START_AETHERIUM)
	_populate(z, zone_id, db)
	hero.visit(zone_id, db)
	return z


## A zone as it is before the hero first walks in: its people and things, no hero.
static func build_zone(zone_id: String, db: ContentDB, start_minute := 480) -> Zone:
	var z := Zone.new()
	z.id = zone_id
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(LAYOUTS[zone_id]))
	z.now = start_minute * Zone.TICKS_PER_TURN
	z.deeds = DeedLog.new(zone_id)
	_populate(z, zone_id, db)
	return z


## A zone saved by an older build gains what later milestones added to it: new hidden things and
## chests (by their stable ids) and new water where its ground is still clear.
static func upgrade(z: Zone, db: ContentDB) -> void:
	if z.built_for >= BUILT_FOR or not LAYOUTS.has(z.id):
		return
	var now_grid := TileGrid.from_layout(PackedStringArray(LAYOUTS[z.id]))
	for y in mini(now_grid.height, z.grid.height):
		for x in mini(now_grid.width, z.grid.width):
			var p := Vector2i(x, y)
			if now_grid.terrain(p) == TileGrid.WATER and z.grid.terrain(p) == TileGrid.FLOOR and z.blocker(p) == "":
				z.grid.set_terrain(p, TileGrid.WATER)
	_place_things(z, z.id, db, z.built_for)
	z.built_for = BUILT_FOR


static func _populate(z: Zone, zone_id: String, db: ContentDB) -> void:
	for mark: String in z.grid.markers:
		if mark == "H" or not MARKERS.has(mark):
			continue
		var spots: Array = z.grid.markers[mark]
		for n in spots.size():
			var blueprint := str(MARKERS[mark])
			var eid := blueprint if spots.size() == 1 else "%s_%d" % [blueprint, n]
			if (NAMED.get(zone_id, {}) as Dictionary).has(mark):
				var named: Variant = NAMED[zone_id][mark]
				eid = str(named[n]) if named is Array else str(named)
			z.add(db.blueprints.spawn(blueprint, eid), spots[n])
	_place_things(z, zone_id, db, -1)
	z.built_for = BUILT_FOR
	for person: String in PEOPLE:
		if z.entities.has(person):
			_dress(z, z.entities[person], PEOPLE[person], db)
	for eid: String in z.entities:
		var sanctuary := (z.entities[eid] as Entity).get_part("Sanctuary") as Sanctuary
		if sanctuary != null:
			sanctuary.place = zone_id
	if zone_id == "church_bay":
		_people_of_church_bay(z)
	z.plan_all()


## Places the zone's hidden things and chests added after milestone `after` (-1: all of them).
static func _place_things(z: Zone, zone_id: String, db: ContentDB, after: int) -> void:
	for thing: Dictionary in HIDDEN.get(zone_id, []):
		if int(thing.get("since", 0)) <= after or z.entities.has(str(thing["id"])):
			continue
		var e := db.blueprints.spawn(str(thing["blueprint"]), str(thing["id"]))
		Zone.hide_thing(e, int(thing["difficulty"]), str(thing.get("secret", "")))
		z.add(e, thing["at"])
	for thing: Dictionary in SALVAGE.get(zone_id, []):
		if int(thing.get("since", 0)) > after and not z.entities.has(str(thing["id"])):
			z.add(db.blueprints.spawn(str(thing["blueprint"]), str(thing["id"])), thing["at"])
	for thing: Dictionary in LORE.get(zone_id, []):
		if int(thing.get("since", 0)) <= after or z.entities.has(str(thing["id"])):
			continue
		var lore := db.blueprints.spawn(str(thing["blueprint"]), str(thing["id"]))
		var mark := lore.get_part("HistoryMark") as HistoryMark
		if mark != null:
			mark.slot = int(thing.get("slot", 0))
		var cache := lore.get_part("RelicCache") as RelicCache
		if cache != null:
			cache.difficulty = int(thing.get("difficulty", cache.difficulty))
		# A saved zone may have someone or something on the spot; stand on the nearest free tile.
		if not z.add(lore, thing["at"]):
			z.add(lore, z.place_near(lore, thing["at"]))
	for box: Dictionary in CONTAINERS.get(zone_id, []):
		if int(box.get("since", 0)) <= after or z.entities.has(str(box["id"])):
			continue
		var chest := db.blueprints.spawn("chest", str(box["id"]))
		(chest.get_part("ItemContainer") as ItemContainer).owner = str(box.get("owner", ""))
		z.add(chest, box["at"])
		var n := 0
		for bp_id: String in box["items"]:
			z.give(chest, db.blueprints.spawn(bp_id, "%s_%s_%d" % [box["id"], bp_id, n]))
			n += 1


## Names a person, gives them their words and their goods.
static func _dress(z: Zone, e: Entity, person: Dictionary, db: ContentDB) -> void:
	(e.get_part("Render") as Render).name = str(person["name"])
	(e.get_part("Description") as Description).text = str(person["text"])
	var talk := PartRegistry.create("Conversation") as Conversation
	talk.conversation = str(person["conversation"])
	talk.secret_id = str(person.get("secret_id", ""))
	talk.secret_text = str(person.get("secret_text", ""))
	talk.teaches = str(person.get("teaches", ""))
	talk.teaches_recipe = str(person.get("recipe", ""))
	talk.lore = bool(person.get("lore", false))
	e.add_part(talk)
	if not (person.get("goods", []) as Array).is_empty():
		Trade.stock(z, e, PackedStringArray(person["goods"]))
	if int(person.get("aetherium", 0)) > 0:
		Trade.add_aetherium(z, e, int(person["aetherium"]))


## Cathal lives at the doorway of the west cottage: the slip at 06:00, the harbour wall at
## noon, home at 18:00. The ram grazes its field, comes down to the green above the
## harbour from 08:30, and goes back up at 15:00; it charges whoever it sees on the way.
static func _people_of_church_bay(z: Zone) -> void:
	var cathal: Entity = z.entities["cathal"]
	var schedule := PartRegistry.create("Schedule") as Schedule
	schedule.home = cathal.pos
	schedule.entries = [
		{"from": 6 * 60, "at": z.grid.markers["1"][0], "activity": "mending nets"},
		{"from": 12 * 60, "at": z.grid.markers["2"][0], "activity": "eating"},
		{"from": 18 * 60, "at": cathal.pos, "activity": "resting"},
	]
	cathal.add_part(schedule)
	var ram: Entity = z.entities["system_ram"]
	var daily := PartRegistry.create("Schedule") as Schedule
	daily.home = ram.pos
	daily.entries = [
		{"from": 6 * 60, "at": ram.pos, "activity": "grazing"},
		{"from": 8 * 60 + 30, "at": z.grid.markers["3"][0], "activity": "nosing round the harbour"},
		{"from": 15 * 60, "at": ram.pos, "activity": "grazing"},
	]
	ram.add_part(daily)
	var siobhan: Entity = z.entities["siobhan"]
	var minding := PartRegistry.create("Schedule") as Schedule
	minding.home = siobhan.pos
	minding.entries = [{"from": 0, "at": siobhan.pos, "activity": "minding the Boathouse"}]
	siobhan.add_part(minding)
