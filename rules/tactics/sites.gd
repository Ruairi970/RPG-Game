class_name Sites
extends RefCounted
## Hand-built Earth sites for grid fights (Q1). Layout legend in TileGrid; letters
## mark starts: H hero, h rail hound, s seal bull, f foghorn (prop).

const LAYOUTS := {
	# A flooded tram platform: two fast hounds that go for the legs.
	"platform": [
		"##############",
		"#....:.......#",
		"#.H......=...#",
		"#....~~......#",
		"#.....~~...h.#",
		"#..::......h.#",
		"##############",
	],
	# The East Lighthouse yard on Rathlin: a System-swollen seal bull, slow and heavy, that hunts
	# sound. The old foghorn can still be sounded to pull it away.
	"east_light": [
		"############",
		"#..........#",
		"#.H...#....#",
		"#.....#..s.#",
		"#..f.......#",
		"#......::..#",
		"############",
	],
}


static func ids() -> PackedStringArray:
	return PackedStringArray(LAYOUTS.keys())


## Builds a fight for this hero. `options`: ambush, damage_bonus, items, hero_effects.
static func build(site_id: String, fight_id: String, hero: Hero, db: ContentDB, options: Dictionary = {}) -> TacticsFight:
	var grid := TileGrid.from_layout(PackedStringArray(LAYOUTS[site_id]))
	var fight := TacticsFight.new(fight_id, grid)
	fight.ambush = bool(options.get("ambush", false))
	fight.damage_bonus = int(options.get("damage_bonus", 0))
	fight.items = (options.get("items", {"rock": 2, "noisemaker": 1}) as Dictionary).duplicate()
	fight.hero_effects = PackedStringArray(options.get("hero_effects", hero.effects(db)))
	var d := hero.derived(db)
	var h := TacticsActor.new("hero", "survivor", TacticsActor.TEAM_PLAYER, hero.body)
	h.speed = int(d["speed"])
	h.strike = int(d["strike"])
	fight.max_energy = int(d["max_energy"])
	fight.energy_restored = int(d["restored"])
	fight.max_cast = int(d["max_cast"])
	fight.hold_value = int(d["hold"])
	fight.add_actor(h, _at(grid, "H", 0))
	var count := 0
	for marker: String in grid.markers:
		for i in (grid.markers[marker] as Array).size():
			var at: Vector2i = grid.markers[marker][i]
			match marker:
				"h":
					var hound := TacticsActor.new("hound_%d" % i, "rail_hound", TacticsActor.TEAM_ENEMY, Body.humanoid(4, 3, 3))
					hound.speed = 6
					hound.strike = 1
					hound.tags = PackedStringArray(["tracks_hero"])
					hound.aim_parts = PackedStringArray(["leg_l", "arm_r", "leg_r", "arm_l"])
					fight.add_actor(hound, at)
				"s":
					var bull := TacticsActor.new("seal_bull", "seal_bull", TacticsActor.TEAM_ENEMY, Body.humanoid(6, 4, 4))
					bull.speed = 2
					bull.strike = 3
					bull.tags = PackedStringArray(["hunts_sound"])
					fight.add_actor(bull, at)
				"f":
					fight.add_prop("foghorn_%d" % i, "foghorn", at)
			count += 1
	fight.start()
	return fight


static func _at(grid: TileGrid, marker: String, index: int) -> Vector2i:
	return grid.markers[marker][index]
