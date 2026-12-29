extends GutTest
## Checks the buildings of the street circuits.


func test_no_building_stands_on_the_track() -> void:
	var circuit: Circuit = Fixtures.circuit("dsm")
	var builder := CityBuilder.new(circuit, SceneryPlan.new(circuit.path))
	var city: MeshInstance3D = autofree(builder.build(null, Color.GRAY))
	var vertices: PackedVector3Array = city.mesh.surface_get_arrays(0)[
		Mesh.ARRAY_VERTEX
	]
	assert_gt(vertices.size(), 1000)
	var nearest: float = INF
	for vertex: Vector3 in vertices:
		var place := Vector2(vertex.x, vertex.z)
		if circuit.ground.distance_at(place) < 40.0:
			var index: int = circuit.path.nearest_anywhere(place)
			nearest = minf(nearest, circuit.path.points[index].distance_to(place))
	assert_gt(nearest, circuit.path.definition.half_width + 1.0)


func test_clear_of_road() -> void:
	var circuit: Circuit = Fixtures.circuit("dsm")
	var builder := CityBuilder.new(circuit, SceneryPlan.new(circuit.path))
	var on_road := Rect2(
			circuit.path.points[50] - Vector2.ONE * 5.0, Vector2.ONE * 10.0
	)
	assert_false(builder.is_clear_of_road(on_road))
	assert_true(builder.is_clear_of_road(Rect2(900.0, 900.0, 10.0, 10.0)))


func test_plain_buildings_keep_off_taken_ground() -> void:
	var circuit: Circuit = Fixtures.circuit("dsm")
	var plan := SceneryPlan.new(circuit.path)
	var taken := Rect2(
			circuit.path.from_layout(Vector2(-820, -90)), Vector2(80.0, 80.0)
	)
	var city: MeshInstance3D = autofree(
			CityBuilder.new(circuit, plan, [taken]).build(null, Color.GRAY)
	)
	var vertices: PackedVector3Array = city.mesh.surface_get_arrays(0)[
		Mesh.ARRAY_VERTEX
	]
	for vertex: Vector3 in vertices:
		if taken.has_point(Vector2(vertex.x, vertex.z)):
			fail_test("A building stands at %s" % vertex)
			return
	pass_test("The ground is free")


func test_performance_of_a_city() -> void:
	var circuit: Circuit = Fixtures.circuit("dsm")
	var builder := CityBuilder.new(circuit, SceneryPlan.new(circuit.path))
	var work: Callable = func() -> void: builder.build(null, Color.GRAY).free()
	assert_lt(Fixtures.time_ms(work, 1), 1500.0, "Des Moines")
