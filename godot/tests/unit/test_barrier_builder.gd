extends GutTest
## Checks walls and fences.


func test_streets_are_walled_in_and_road_courses_are_not() -> void:
	assert_gt(_height_of("dsm"), 3.5, "wall and fence")
	var streets: BarrierBuilder = _builder("dsm")
	assert_eq(streets.wall_height(), BarrierBuilder.STREET_WALL)
	assert_eq(_builder("iowa").wall_height(), BarrierBuilder.OVAL_WALL)


func test_walls_stand_beside_the_road() -> void:
	var circuit: Circuit = Fixtures.circuit("dsm")
	var root: Node3D = autofree(_builder("dsm").build())
	var mesh: Mesh = (root.get_child(0) as MeshInstance3D).mesh
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for number: int in range(0, vertices.size(), 211):
		var place := Vector2(vertices[number].x, vertices[number].z)
		var side: float = absf(
				circuit.path.side_of(place, circuit.path.nearest_anywhere(place))
		)
		assert_gt(side, circuit.path.definition.half_width - 0.3)


func test_performance_of_street_walls() -> void:
	var work: Callable = func() -> void: _builder("dsm").build().free()
	assert_lt(Fixtures.time_ms(work, 1), 1500.0, "the streets of Des Moines")


func _builder(track_id: String) -> BarrierBuilder:
	var circuit: Circuit = Fixtures.circuit(track_id)
	return BarrierBuilder.new(circuit.surface, WorldMaterials.new(circuit.theme))


func _height_of(track_id: String) -> float:
	var root: Node3D = autofree(_builder(track_id).build())
	var highest: float = 0.0
	for part: Node in root.find_children("*", "MeshInstance3D", true, false):
		highest = maxf(highest, (part as MeshInstance3D).mesh.get_aabb().end.y)
	return highest - Fixtures.circuit(track_id).path.heights[0]
