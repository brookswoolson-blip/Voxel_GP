extends GutTest
## Checks where the fence round the grounds stands.


func test_it_stands_clear_of_the_whole_track() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var line := FenceLine.new(circuit.surface)
	var found: int = 0
	for index: int in range(0, circuit.path.count, 25):
		for side: float in [-1.0, 1.0]:
			if not line.is_here(index, side):
				continue
			found += 1
			var spot: Vector2 = line.spot(index, side)
			var nearest: int = circuit.path.nearest_anywhere(spot)
			var apart: float = spot.distance_to(circuit.path.points[nearest])
			assert_almost_eq(apart, line.distance(), FenceLine.SLACK + 0.01)
	assert_gt(found, 50)


func test_wider_tracks_push_it_out() -> void:
	var standard := FenceLine.new(Fixtures.circuit("ra").surface)
	var wide := FenceLine.new(Fixtures.circuit("iowa").surface)
	assert_eq(standard.distance(), TrackSurface.FENCE)
	assert_eq(wide.distance(), TrackSurface.FENCE + 3.0)


func test_its_foot_is_in_the_ground() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var line := FenceLine.new(circuit.surface)
	var foot: Vector3 = line.foot(100, 1.0)
	var spot: Vector2 = line.spot(100, 1.0)
	assert_almost_eq(Vector2(foot.x, foot.z), spot, Vector2.ONE * 0.001)
	var ground: float = circuit.surface.height_at(spot, 100)
	assert_almost_eq(foot.y, ground - FenceLine.SUNK, 0.001)


func test_streets_have_none() -> void:
	var line := FenceLine.new(Fixtures.circuit("dsm").surface)
	for index: int in range(0, 1000, 50):
		assert_false(line.is_here(index, 1.0))


func test_performance_of_checking_a_lap() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var line := FenceLine.new(circuit.surface)
	var work: Callable = func() -> void:
		for index: int in range(0, circuit.path.count, 2):
			line.is_here(index, 1.0)
	assert_lt(Fixtures.time_ms(work), 2500.0, "Road America")
