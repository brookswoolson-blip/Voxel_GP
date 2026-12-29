extends GutTest
## Checks centrelines built from surveyed points.


func test_a_square_of_points() -> void:
	var line: Centreline = PointLayout.new(_square()).build()
	assert_eq(line.points.size(), 400)
	assert_almost_eq(line.spacing, 1.0, 0.0001)
	assert_almost_eq(line.points[0], Vector2(100.0, 0.0), Vector2.ONE * 0.001)
	assert_almost_eq(line.points[50], Vector2(100.0, -50.0), Vector2.ONE * 0.001)
	assert_almost_eq(line.heights[50], 5.0, 0.0001)


func test_a_section_over_the_line_is_split() -> void:
	var line: Centreline = PointLayout.new(_square()).build()
	assert_eq(line.sections.size(), 2)
	assert_eq(line.sections[0].last, 399)
	assert_eq(line.sections[1].first, 0)
	assert_eq(line.sections[1].last, 100)


func test_performance_of_laguna() -> void:
	var track: TrackDefinition = Fixtures.tracks().find("laguna")
	var work: Callable = func() -> void: PointLayout.new(track.shape).build()
	assert_lt(Fixtures.time_ms(work), 30.0, "Laguna Seca")


func _square() -> Dictionary:
	return {
		"points": [[0, 0, 0], [100, 0, 0], [100, 100, 10], [0, 100, 10]],
		"start_index": 1,
		"sections": [{ "from": 0, "to": 2, "name": "First Side" }],
	}
