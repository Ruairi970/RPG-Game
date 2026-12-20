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
	# sheep fields to the north-east. Cathal mends nets on the slip in the mornings.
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
		"%%...........3......::..........",
		"%%............2.................",
		"%%..........===========.........",
		"%%........o.....................",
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
		"..................s........:%%%%",
		"..............::...........:%%%%",
		".............................%%%",
		"..........::.................%%%",
		"..........................::%%%%",
		"%%%%.....................::%%%%%",
		"%%%%%%%%::::::::%%%%%%%%%%%%%%%%",
		"%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%",
	],
}

const MARKERS := {
	"H": "survivor", "h": "rail_hound", "s": "seal_bull", "f": "foghorn",
	"i": "islander", "r": "system_ram", "o": "rock", "c": "currach",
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
## The world map: each place's name and the land it is on. Travel goes along the edges
## between places you have been, on the same land.
const MAP := {
	"ballycastle_harbour": {"name": "Ballycastle harbour", "land": "mainland"},
	"ballycastle_seafront": {"name": "Ballycastle seafront", "land": "mainland"},
	"church_bay": {"name": "Church Bay", "land": "Rathlin"},
	"brockley": {"name": "Brockley", "land": "Rathlin"},
	"east_light": {"name": "the East Lighthouse", "land": "Rathlin"},
}
const TRAVEL_TURNS_PER_ZONE := 30
## Rowing across the Sound: from a slip to the other side's slip, in turns.
const CROSSINGS := {
	"ballycastle_harbour": {"to": "church_bay", "turns": 90},
	"church_bay": {"to": "ballycastle_harbour", "turns": 90},
}
## Where a boat lies at each slip.
const MOORINGS := {"ballycastle_harbour": Vector2i(6, 1), "church_bay": Vector2i(7, 19)}
## Entity ids for named people, by zone and marker.
## A list names each of several things from one marker, in reading order.
const NAMED := {
	"church_bay": {"i": "cathal"},
	"ballycastle_harbour": {"h": ["terminal_hound", "marina_hound"]},
}
## What the hero carries in: two rocks and a noisemaker.
const KIT := ["rock", "rock", "noisemaker"]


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
	var i := 0
	for item_id: String in KIT:
		z.give(h, db.blueprints.spawn(item_id, "kit_%s_%d" % [item_id, i]))
		i += 1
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
	if zone_id == "church_bay":
		_people_of_church_bay(z)
	z.plan_all()


## Cathal lives at the doorway of the west cottage: the slip at 06:00, the harbour wall at
## noon, home at 18:00. The ram grazes its field, comes down to the green above the
## harbour from 08:30, and goes back up at 15:00; it charges whoever it sees on the way.
static func _people_of_church_bay(z: Zone) -> void:
	var cathal: Entity = z.entities["cathal"]
	(cathal.get_part("Render") as Render).name = "Cathal"
	(cathal.get_part("Description") as Description).text = "Cathal, who mends nets on the slip most mornings and knows every rock in the bay."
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
