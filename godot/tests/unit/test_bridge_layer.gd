extends GutTest
## Checks that roads run over rivers rather than through them.


func test_the_road_runs_level_from_bank_to_bank() -> void:
	var line: Centreline = _valley()
	BridgeLayer.lay(line, [{ "from": [20, 0], "to": [60, 0] }], 1.0)
	assert_almost_eq(line.heights[20], 10.0, 0.001)
	assert_almost_eq(line.heights[40], 11.0, 0.001)
	assert_almost_eq(line.heights[60], 12.0, 0.001)
	assert_eq(line.decks[40], 1)
	assert_eq(line.decks[10], 0)
	assert_eq(line.heights[70], 12.0, "the land stays as it is")


func test_a_bridge_over_the_start_line() -> void:
	var line: Centreline = _valley()
	BridgeLayer.lay(line, [{ "from": [95, 0], "to": [5, 0] }], 1.0)
	assert_eq(line.decks[0], 1)
	assert_eq(line.decks[50], 0)


func test_without_bridges_nothing_changes() -> void:
	var line: Centreline = _valley()
	var before: PackedFloat32Array = line.heights.duplicate()
	BridgeLayer.lay(line, [], 1.0)
	assert_eq(line.heights, before)


func test_performance_of_two_bridges() -> void:
	var track: TrackDefinition = Fixtures.tracks().find("dsm")
	var line := Centreline.new()
	line.points.resize(3000)
	line.heights.resize(3000)
	var work: Callable = func() -> void:
		BridgeLayer.lay(line, track.shape["bridges"], 1.0)
	assert_lt(Fixtures.time_ms(work), 20.0)


## A straight line of a hundred metres that dips into a river halfway.
func _valley() -> Centreline:
	var line := Centreline.new()
	for index: int in 100:
		line.points.append(Vector2(index, 0.0))
		var bank: float = 10.0 if index < 50 else 12.0
		line.heights.append(0.0 if absi(index - 40) < 15 else bank)
	return line
