extends GutTest
## Checks the CPU drivers' lines against the original game's.


func test_arcade_line_matches_the_original() -> void:
	for track_id: String in ["ra", "sp", "iowa", "spa", "laguna"]:
		var path: TrackPath = Fixtures.circuit(track_id).path
		var line: PackedFloat32Array = RacingLine.from_bends(path)
		assert_lt(_worst(line, track_id, "arcade_line"), 0.01, track_id)


func test_least_curvature_line_matches_the_original() -> void:
	for track_id: String in ["i29", "lime"]:
		var path: TrackPath = Fixtures.circuit(track_id).path
		var line: PackedFloat32Array = RacingLine.least_curvature(path)
		assert_lt(_worst(line, track_id, "tyre_line"), 0.05, track_id)


func test_lines_stay_on_the_road() -> void:
	var path: TrackPath = Fixtures.circuit("sp").path
	for side: float in RacingLine.from_bends(path):
		assert_true(absf(side) <= RacingLine.STREET_LIMIT + 0.001)
	assert_eq(RacingLine.limit(Fixtures.circuit("ra").path), RacingLine.ROAD_LIMIT)


func test_performance_of_the_least_curvature_search() -> void:
	var path: TrackPath = Fixtures.circuit("lime").path
	var work: Callable = func() -> void: RacingLine.least_curvature(path)
	assert_lt(Fixtures.time_ms(work, 1), 4000.0, "a whole search")


func _worst(line: PackedFloat32Array, track_id: String, column: String) -> float:
	var expected: Dictionary = Fixtures.original("tracks.json")[track_id]
	var worst: float = 0.0
	for row: int in expected["at"].size():
		var index: int = int(expected["at"][row])
		worst = maxf(worst, absf(line[index] - float(expected[column][row])))
	return worst
