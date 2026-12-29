extends GutTest
## Checks grandstands and the pit building.


func test_stands_are_where_the_track_has_them() -> void:
	var circuit: Circuit = Fixtures.circuit("iowa")
	var node: MeshInstance3D = autofree(_build(circuit))
	var vertices: PackedVector3Array = node.mesh.surface_get_arrays(0)[
		Mesh.ARRAY_VERTEX
	]
	assert_gt(vertices.size(), 5000)
	for number: int in range(0, vertices.size(), 499):
		var place := Vector2(vertices[number].x, vertices[number].z)
		var index: int = circuit.path.nearest_anywhere(place)
		assert_gt(
				absf(circuit.path.side_of(place, index)), circuit.path.definition.half_width
		)


func test_performance_of_a_speedway() -> void:
	var circuit: Circuit = Fixtures.circuit("iowa")
	var work: Callable = func() -> void: _build(circuit).free()
	assert_lt(Fixtures.time_ms(work, 1), 3000.0, "Iowa Speedway")


func _build(circuit: Circuit) -> MeshInstance3D:
	return StandBuilder.new(circuit.surface, WorldMaterials.new(circuit.theme)).build()
