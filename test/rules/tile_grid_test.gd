extends GdUnitTestSuite
## The grid: line of sight, walls and paths (moved from the Q1 fight tests in Bones 1).


func test_walls_block_sight_low_walls_do_not() -> void:
	var grid := TileGrid.from_layout(PackedStringArray(["a.#.b", "a.=.b"]))
	assert_bool(grid.can_see(Vector2i(0, 0), Vector2i(4, 0))).is_false()
	assert_bool(grid.can_see(Vector2i(0, 1), Vector2i(4, 1))).is_true()
	assert_bool(grid.blocks_move(Vector2i(2, 1))).is_true()


func test_line_of_sight_is_symmetric() -> void:
	var grid := TileGrid.from_layout(PackedStringArray([
		"........", "..#.....", ".....#..", "...#....", "........",
	]))
	for ax in 8:
		for ay in 5:
			for bx in 8:
				for by in 5:
					var a := Vector2i(ax, ay)
					var b := Vector2i(bx, by)
					assert_bool(grid.can_see(a, b)).override_failure_message("%s %s" % [a, b]).is_equal(grid.can_see(b, a))


func test_paths_go_round_walls_without_cutting_corners() -> void:
	var grid := TileGrid.from_layout(PackedStringArray(["...", ".#.", "..."]))
	assert_bool(grid.can_step(Vector2i(0, 1), Vector2i(1, 0))).is_false()  # would cut the wall's corner
	var steps := grid.path(Vector2i(0, 0), Vector2i(2, 2), {})
	assert_int(steps.size()).is_equal(4)
	assert_bool(steps.has(Vector2i(1, 1))).is_false()


func test_rubble_and_water_cost_more_so_paths_avoid_them() -> void:
	var grid := TileGrid.from_layout(PackedStringArray(["....", ".::.", "...."]))
	var steps := grid.path(Vector2i(0, 1), Vector2i(3, 1), {})
	for p in steps:
		assert_str(grid.terrain(p)).is_not_equal(TileGrid.RUBBLE)

