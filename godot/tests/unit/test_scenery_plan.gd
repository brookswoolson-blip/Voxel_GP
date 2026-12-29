extends GutTest
## Checks the plans of the surroundings.


func test_only_some_circuits_have_one() -> void:
	assert_false(SceneryPlan.new(Fixtures.circuit("dsm").path).is_empty())
	assert_true(SceneryPlan.new(Fixtures.circuit("ra").path).is_empty())


func test_streets_are_tarmac() -> void:
	var circuit: Circuit = Fixtures.circuit("dsm")
	var plan := SceneryPlan.new(circuit.path)
	var map := GroundMap.new()
	plan.lay_ground(map, HeightField.new(circuit.surface))
	var street := Vector2(plan.data["streets_x"][0], plan.data["streets_y"][0])
	assert_eq(map.kind_at(circuit.path.from_layout(street)), GroundMap.Kind.TARMAC)


func test_plan_and_map_corners_agree() -> void:
	var path: TrackPath = Fixtures.circuit("dsm").path
	var area: Rect2 = SceneryPlan.new(path).to_map(0.0, 0.0, 30.0, 40.0)
	assert_almost_eq(area.size, Vector2(30.0, 40.0), Vector2.ONE * 0.01)
	assert_true(area.grow(0.1).has_point(path.from_layout(Vector2(30.0, 40.0))))


func test_buildings_by_position_and_by_layout() -> void:
	var path: TrackPath = Fixtures.circuit("dsm").path
	var plan := SceneryPlan.new(path)
	assert_eq(
			plan.centre_of({ "x": -380, "y": 690 }), path.from_layout(Vector2(-380, 690))
	)
	# Grand Avenue at 7th Street.
	var corner: Vector2 = plan.centre_of(
			{ "latitude": 41.587511, "longitude": -93.626527 }
	)
	assert_almost_eq(corner, path.from_layout(Vector2(-630, 315)), Vector2.ONE * 3.0)


func test_performance_of_laying_ground() -> void:
	var circuit: Circuit = Fixtures.circuit("dsm")
	var field := HeightField.new(circuit.surface)
	var plan := SceneryPlan.new(circuit.path)
	var work: Callable = func() -> void: plan.lay_ground(GroundMap.new(), field)
	assert_lt(Fixtures.time_ms(work, 1), 3000.0, "Des Moines")
