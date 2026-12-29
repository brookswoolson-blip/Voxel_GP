extends GutTest
## Checks quads and boxes for the scenery.


func test_faces_point_the_way_they_are_told() -> void:
	for facing: Vector3 in [Vector3.UP, Vector3.DOWN]:
		var mesh := MeshBuilder.new()
		var corners := PackedVector3Array(
				[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)]
		)
		mesh.add_quad(corners, facing, Color.RED)
		var arrays: Array = mesh.build(null).surface_get_arrays(0)
		assert_almost_eq(arrays[Mesh.ARRAY_NORMAL][0], facing, Vector3.ONE * 0.001)
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var a: Vector3 = corners[order[0]]
		var turn: Vector3 = (corners[order[1]] - a).cross(corners[order[2]] - a)
		assert_lt(turn.dot(facing), 0.0, "front faces run clockwise")


func test_a_box() -> void:
	var mesh := MeshBuilder.new()
	assert_true(mesh.is_empty())
	mesh.add_box(Vector3(1.0, 2.0, 3.0), Vector3(4.0, 5.0, 6.0), Color.RED)
	assert_false(mesh.is_empty())
	var built: ArrayMesh = mesh.build(null)
	assert_almost_eq(
			built.get_aabb().position, Vector3(1.0, 2.0, 3.0), Vector3.ONE * 0.01
	)
	assert_almost_eq(built.get_aabb().size, Vector3(4.0, 5.0, 6.0), Vector3.ONE * 0.01)
	assert_eq(built.surface_get_array_len(0), 20, "four walls and a roof")


func test_an_empty_mesh_is_allowed() -> void:
	assert_eq(MeshBuilder.new().build(null).get_surface_count(), 0)


func test_performance_of_boxes() -> void:
	var work: Callable = func() -> void:
		var mesh := MeshBuilder.new()
		for _number: int in 500:
			mesh.add_box(Vector3.ZERO, Vector3.ONE, Color.RED)
		mesh.build(null)
	assert_lt(Fixtures.time_ms(work), 100.0, "five hundred boxes")
