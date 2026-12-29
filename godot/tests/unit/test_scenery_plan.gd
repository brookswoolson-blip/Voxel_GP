extends GutTest
## Checks the plans of the surroundings.


func test_only_some_circuits_have_one() -> void:
	assert_false(SceneryPlan.new(Fixtures.circuit("dsm").path).is_empty())
	assert_true(SceneryPlan.new(Fixtures.circuit("ra").path).is_empty())


func test_streets_are_tarmac() -> void:
	var circuit: Circuit = Fixtures.circuit("sp")
	var plan := SceneryPlan.new(circuit.path)
	var map := GroundMap.new()
	plan.lay_ground(map, HeightField.new(circuit.surface))
	var beach_street := Vector2(plan.data["streets_x"][0], plan.data["streets_y"][0])
	assert_eq(
			map.kind_at(circuit.path.from_layout(beach_street)), GroundMap.Kind.TARMAC
	)


func test_plan_and_map_corners_agree() -> void:
	var path: TrackPath = Fixtures.circuit("dsm").path
	var area: Rect2 = SceneryPlan.new(path).to_map(0.0, 0.0, 30.0, 40.0)
	assert_almost_eq(area.size, Vector2(30.0, 40.0), Vector2.ONE * 0.01)
	assert_true(area.grow(0.1).has_point(path.from_layout(Vector2(30.0, 40.0))))


func test_places_by_latitude_and_longitude() -> void:
	var path: TrackPath = Fixtures.circuit("dsm").path
	# Grand Avenue at 2nd Avenue is a corner of the circuit.
	var corner: Vector2 = SceneryPlan.new(path).centre_of(
			{ "latitude": 41.588827, "longitude": -93.620281 }
	)
	var nearest: int = path.nearest_anywhere(corner)
	assert_lt(corner.distance_to(path.points[nearest]), 11.0)
	assert_string_contains(path.section_title(nearest), "2nd Avenue")


func test_performance_of_laying_ground() -> void:
	var circuit: Circuit = Fixtures.circuit("dsm")
	var field := HeightField.new(circuit.surface)
	var plan := SceneryPlan.new(circuit.path)
	var work: Callable = func() -> void: plan.lay_ground(GroundMap.new(), field)
	assert_lt(Fixtures.time_ms(work, 1), 3000.0, "Des Moines")
