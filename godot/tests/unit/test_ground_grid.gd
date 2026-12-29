extends GutTest
## Checks the wide land around a circuit.


func test_distance_grows_away_from_the_track() -> void:
	var circuit: Circuit = Fixtures.circuit("iowa")
	var there: Vector2 = circuit.path.points[0]
	assert_lt(circuit.ground.distance_at(there), GroundGrid.CELL)
	var corner: Vector2 = Vector2.ONE * GroundGrid.MAP_SIZE * 0.45
	var nearest: float = INF
	for point: Vector2 in circuit.path.points:
		nearest = minf(nearest, point.distance_to(corner))
	assert_almost_eq(circuit.ground.distance_at(corner), nearest, GroundGrid.CELL)


func test_land_meets_the_track() -> void:
	var circuit: Circuit = Fixtures.circuit("spa")
	for index: int in range(0, circuit.path.count, 400):
		var land: float = circuit.ground.height_at(circuit.path.points[index])
		assert_almost_eq(land, circuit.path.heights[index], 4.0)


func test_hills_are_gentle() -> void:
	for step: int in 200:
		var here := Vector2(step * 10.0 - 1000.0, step * 3.0)
		var rise: float = (
				GroundGrid.hills(here + Vector2(1.0, 0.0)) - GroundGrid.hills(here)
		)
		assert_lt(absf(rise), 1.0)


func test_performance_of_building() -> void:
	var path: TrackPath = Fixtures.circuit("iowa").path
	var work: Callable = func() -> void: GroundGrid.new(path, 1.0)
	assert_lt(Fixtures.time_ms(work, 1), 2500.0, "a whole grid")
