extends GutTest
## Checks every circuit's centreline against figures taken from the original game. Des Moines has
## none: it follows its real streets here, which it didn't there.

const REDRAWN = "dsm"


func test_every_circuit_matches_the_original() -> void:
	var reference: Dictionary = Fixtures.original("tracks.json")
	for track: TrackDefinition in Fixtures.tracks().tracks:
		if track.id == REDRAWN:
			continue
		var expected: Dictionary = reference[track.id]
		var path := TrackPath.new(track)
		assert_eq(path.count, int(expected["count"]), track.id + " point count")
		assert_almost_eq(
				path.length, float(expected["length"]), 0.5, track.id + " length"
		)
		var worst: Dictionary[String, float] = _worst_differences(path, expected)
		assert_lt(worst["place"], 0.05, track.id + " position")
		assert_lt(worst["height"], 0.01, track.id + " height")
		assert_lt(worst["heading"], 0.002, track.id + " heading")
		assert_lt(worst["curvature"], 0.00005, track.id + " curvature")
		assert_lt(worst["bank"], 0.0005, track.id + " bank")


func test_section_names_match_the_original() -> void:
	var reference: Dictionary = Fixtures.original("tracks.json")
	for track: TrackDefinition in Fixtures.tracks().tracks:
		if track.id == REDRAWN:
			continue
		var path := TrackPath.new(track)
		for segment: Array in reference[track.id]["segments"]:
			var middle: int = (int(segment[0]) + int(segment[1])) / 2
			var title: String = TrackSection.title_case(segment[2])
			assert_eq(path.section_title(middle), title, track.id)


func test_des_moines_is_as_long_as_the_race_was() -> void:
	var path: TrackPath = Fixtures.circuit(REDRAWN).path
	assert_almost_eq(path.length / 1609.34, 1.8, 0.05, "miles")
	assert_eq(path.section_title(5), "Crocker Street")


func test_bridges_run_level_over_the_river() -> void:
	var circuit: Circuit = Fixtures.circuit(REDRAWN)
	var path: TrackPath = circuit.path
	var over_water: int = 0
	for index: int in path.count:
		if path.is_bridge(index):
			var grade: float = absf(path.heights[index] - path.heights[index - 1])
			assert_lt(grade, 0.01 * path.spacing, "no dip at %d" % index)
			if path.heights[index] - circuit.ground.height_at(path.points[index]) > 4.0:
				over_water += 1
	assert_between(over_water, 200, 320, "metres over water on two bridges")
	assert_false(Fixtures.circuit("ra").path.is_bridge(5))


func test_the_loop_closes_evenly() -> void:
	for track: TrackDefinition in Fixtures.tracks().tracks:
		var path := TrackPath.new(track)
		var gap: float = path.points[0].distance_to(path.points[-1])
		assert_between(gap, path.spacing * 0.4, path.spacing * 1.2, track.id)


func test_nearest_finds_points_near_and_far() -> void:
	var path: TrackPath = Fixtures.circuit("ra").path
	assert_eq(path.nearest(path.point_beside(500, 4.0), 495), 500)
	assert_eq(path.nearest(path.point_beside(500, 4.0), 2500), 500)
	assert_almost_eq(path.side_of(path.point_beside(500, -3.0), 500), -3.0, 0.001)


func test_layout_coordinates_convert_both_ways() -> void:
	var path: TrackPath = Fixtures.circuit("mph").path
	var there: Vector2 = path.from_layout(Vector2(12.0, -34.0))
	assert_almost_eq(path.to_layout(there), Vector2(12.0, -34.0), Vector2.ONE * 0.01)


func test_performance_of_nearest() -> void:
	var path: TrackPath = Fixtures.circuit("ra").path
	var position: Vector2 = path.point_beside(500, 2.0)
	var work: Callable = func() -> void:
		for _repeat: int in 1000:
			path.nearest(position, 498)
	assert_lt(Fixtures.time_ms(work), 60.0, "a thousand searches")


func _worst_differences(
		path: TrackPath, expected: Dictionary
) -> Dictionary[String, float]:
	var worst: Dictionary[String, float] = {
		"place": 0.0,
		"height": 0.0,
		"heading": 0.0,
		"curvature": 0.0,
		"bank": 0.0,
	}
	var at: Array = expected["at"]
	for row: int in at.size():
		var index: int = int(at[row])
		var place := Vector2(expected["x"][row], expected["y"][row])
		var turned: float = path.headings[index] - float(expected["heading"][row])
		var bank: float = atan(path.banks[index]) - float(expected["bank"][row])
		var bend: float = path.curvatures[index] - float(expected["curvature"][row])
		var climb: float = path.heights[index] - float(expected["height"][row])
		worst["place"] = maxf(worst["place"], place.distance_to(path.points[index]))
		worst["heading"] = maxf(worst["heading"], absf(MathUtils.wrap_angle(turned)))
		worst["bank"] = maxf(worst["bank"], absf(bank))
		worst["curvature"] = maxf(worst["curvature"], absf(bend))
		worst["height"] = maxf(worst["height"], absf(climb))
	return worst
