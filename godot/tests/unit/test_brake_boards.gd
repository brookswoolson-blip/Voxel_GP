extends GutTest
## Checks the marker boards before slow corners.


func test_boards_count_down_to_a_corner() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var places: Array[Vector3i] = BrakeBoards.new(circuit.surface).places()
	assert_gt(places.size(), 9)
	var distances: Dictionary[int, bool] = {}
	for place: Vector3i in places:
		distances[place.z] = true
		assert_true(place.y in [-1, 1])
	assert_eq(distances.size(), 3)
	var unit: float = 1.0
	if circuit.definition.board_unit == "yd":
		unit = BrakeBoards.METRES_PER_YARD
	var apart: int = posmod(places[0].x - places[1].x, circuit.path.count)
	assert_almost_eq(apart * circuit.path.spacing, 50.0 * unit, 2.0)


func test_ovals_have_none() -> void:
	assert_eq(BrakeBoards.new(Fixtures.circuit("iowa").surface).places().size(), 0)


func test_each_place_gets_a_board() -> void:
	var boards := BrakeBoards.new(Fixtures.circuit("ra").surface)
	var root: Node3D = autofree(boards.build())
	assert_eq(root.get_child_count(), boards.places().size())


func test_performance_of_finding_places() -> void:
	var boards := BrakeBoards.new(Fixtures.circuit("ra").surface)
	var work: Callable = func() -> void: boards.places()
	assert_lt(Fixtures.time_ms(work), 60.0, "Road America")
