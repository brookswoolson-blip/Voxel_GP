extends GutTest
## Checks the mesh of the road.


func test_the_road_follows_the_centreline() -> void:
	var guide: DriverGuide = Fixtures.guide("laguna", "arcade")
	var circuit: Circuit = Fixtures.circuit("laguna")
	var road: MeshInstance3D = autofree(
			RoadBuilder.new(circuit.surface, guide.line).build(null)
	)
	var vertices: PackedVector3Array = road.mesh.surface_get_arrays(0)[
		Mesh.ARRAY_VERTEX
	]
	for number: int in range(0, vertices.size(), 97):
		var place := Vector2(vertices[number].x, vertices[number].z)
		var index: int = circuit.path.nearest_anywhere(place)
		assert_lt(absf(circuit.path.side_of(place, index)), 14.0)
		assert_almost_eq(vertices[number].y, circuit.path.heights[index], 2.5)
	assert_gt(vertices.size(), circuit.path.count)


func test_performance_of_road_america() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var line: PackedFloat32Array = Fixtures.guide("ra", "arcade").line
	var work: Callable = func() -> void:
		RoadBuilder.new(circuit.surface, line).build(null).free()
	assert_lt(Fixtures.time_ms(work, 1), 1000.0, "six and a half kilometres")
