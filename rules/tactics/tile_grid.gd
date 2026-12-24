class_name TileGrid
extends RefCounted
## A hand-built site as a grid of tiles (docs/design/tactics.md). Scene-free.
##
## Layout legend: "#" wall, "." floor, "=" low wall (blocks movement, not sight),
## "~" water (costs 2 to enter), ":" rubble (costs 2 to enter), "%" deep water (blocks
## movement, not sight), "|" a built timber wall, "'" a built doorway. Any other character
## is floor; sites use letters to mark where actors and props start.

const FLOOR := "floor"
const WALL := "wall"
const LOW_WALL := "low_wall"
const WATER := "water"
const RUBBLE := "rubble"
const DEEP_WATER := "deep_water"
const TIMBER_WALL := "timber_wall"  # a built wall (blocks movement and sight; breaks like any wall)
const DOORWAY := "doorway"  # a built doorway (open: walk and see through)

const LEGEND := {"#": WALL, ".": FLOOR, "=": LOW_WALL, "~": WATER, ":": RUBBLE, "%": DEEP_WATER, "|": TIMBER_WALL, "'": DOORWAY}
const NEIGHBOURS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]

var width := 0
var height := 0
var tiles: Array = []  # row-major terrain names
var markers: Dictionary = {}  # character -> Array[Vector2i]
var wall_damage: Dictionary = {}  # Vector2i -> damage a wall there has taken (see Walls)


static func from_layout(lines: PackedStringArray) -> TileGrid:
	var grid := TileGrid.new()
	grid.height = lines.size()
	for line in lines:
		grid.width = maxi(grid.width, line.length())
	for y in grid.height:
		for x in grid.width:
			var ch := lines[y][x] if x < lines[y].length() else "#"
			grid.tiles.append(LEGEND.get(ch, FLOOR))
			if not LEGEND.has(ch):
				if not grid.markers.has(ch):
					grid.markers[ch] = []
				grid.markers[ch].append(Vector2i(x, y))
	return grid


## The terrain as layout rows (markers become floor), for saves.
func to_rows() -> PackedStringArray:
	var symbol := {}
	for ch: String in LEGEND:
		symbol[LEGEND[ch]] = ch
	var out := PackedStringArray()
	for y in height:
		var row := ""
		for x in width:
			row += str(symbol[tiles[y * width + x]])
		out.append(row)
	return out


func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height


func set_terrain(p: Vector2i, t: String) -> void:
	if in_bounds(p):
		tiles[p.y * width + p.x] = t


func terrain(p: Vector2i) -> String:
	if not in_bounds(p):
		return WALL
	return tiles[p.y * width + p.x]


func blocks_move(p: Vector2i) -> bool:
	var t := terrain(p)
	return t == WALL or t == LOW_WALL or t == DEEP_WATER or t == TIMBER_WALL


func blocks_sight(p: Vector2i) -> bool:
	return terrain(p) == WALL or terrain(p) == TIMBER_WALL


func enter_cost(p: Vector2i) -> int:
	var t := terrain(p)
	return 2 if t == WATER or t == RUBBLE else 1


static func is_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return a != b and absi(a.x - b.x) <= 1 and absi(a.y - b.y) <= 1


static func distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## A step from a to an adjacent b is legal terrain-wise: no wall, no cutting a wall corner.
func can_step(a: Vector2i, b: Vector2i) -> bool:
	if not is_adjacent(a, b) or blocks_move(b):
		return false
	if a.x != b.x and a.y != b.y:
		if blocks_move(Vector2i(b.x, a.y)) or blocks_move(Vector2i(a.x, b.y)):
			return false
	return true


## Tiles strictly between a and b on a straight line (Bresenham, symmetric order).
func line_between(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var from := a
	var to := b
	var flipped := false
	if b.x < a.x or (b.x == a.x and b.y < a.y):
		from = b
		to = a
		flipped = true
	var out: Array[Vector2i] = []
	var dx := absi(to.x - from.x)
	var dy := -absi(to.y - from.y)
	var sx := 1 if from.x < to.x else -1
	var sy := 1 if from.y < to.y else -1
	var err := dx + dy
	var p := from
	while p != to:
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			p.x += sx
		if e2 <= dx:
			err += dx
			p.y += sy
		if p != to:
			out.append(p)
	if flipped:
		out.reverse()
	return out


## Line of sight: no sight-blocking tile strictly between. Symmetric by construction.
func can_see(a: Vector2i, b: Vector2i) -> bool:
	for p in line_between(a, b):
		if blocks_sight(p):
			return false
	return true


## Cheapest path from a to b (b excluded if `stop_adjacent`), avoiding `occupied`
## tiles. Deterministic: ties break by NEIGHBOURS order. Returns the steps, or [].
func path(a: Vector2i, b: Vector2i, occupied: Dictionary, stop_adjacent: bool = false) -> Array[Vector2i]:
	var best := {a: 0}
	var came := {}
	var frontier: Array = [[0, 0, a]]  # [cost, order, pos]
	var order := 0
	var goal := Vector2i(-1, -1)
	while not frontier.is_empty():
		var pick := 0
		for i in frontier.size():
			if frontier[i][0] < frontier[pick][0] or (frontier[i][0] == frontier[pick][0] and frontier[i][1] < frontier[pick][1]):
				pick = i
		var item: Array = frontier.pop_at(pick)
		var cur: Vector2i = item[2]
		if item[0] > int(best.get(cur, 1 << 30)):
			continue
		if cur == b or (stop_adjacent and is_adjacent(cur, b)):
			goal = cur
			break
		for d in NEIGHBOURS:
			var nxt: Vector2i = cur + d
			if not can_step(cur, nxt):
				continue
			if occupied.has(nxt) and nxt != b:
				continue
			if nxt == b and stop_adjacent:
				continue
			var cost: int = item[0] + enter_cost(nxt)
			if cost < int(best.get(nxt, 1 << 30)):
				best[nxt] = cost
				came[nxt] = cur
				order += 1
				frontier.append([cost, order, nxt])
	var steps: Array[Vector2i] = []
	if goal == Vector2i(-1, -1) or goal == a:
		return steps
	var p := goal
	while p != a:
		steps.push_front(p)
		p = came[p]
	return steps
