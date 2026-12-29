extends GutTest
## Checks collecting quads and turning them into a mesh.


func test_quads_become_triangles() -> void:
	var data: CarMeshData = _one_quad()
	assert_eq(data.quad_count(), 1)
	var mesh: ArrayMesh = data.to_mesh()
	assert_eq(mesh.surface_get_array_len(0), 4)
	assert_eq(mesh.surface_get_array_index_len(0), 6)
	assert_almost_eq(mesh.get_aabb().size, Vector3(1.0, 1.0, 0.0), Vector3.ONE * 0.001)


func test_a_copy_is_separate() -> void:
	var data: CarMeshData = _one_quad()
	var copy: CarMeshData = data.copy()
	copy.vertices[0] = Vector3(9.0, 9.0, 9.0)
	assert_eq(data.vertices[0], Vector3.ZERO)
	assert_eq(copy.materials, data.materials)


func test_performance_of_adding() -> void:
	var corners := PackedVector3Array(
			[Vector3.ZERO, Vector3.RIGHT, Vector3.ONE, Vector3.UP]
	)
	var work: Callable = func() -> void:
		var data := CarMeshData.new()
		for _number: int in 5000:
			data.add_quad(corners, Vector3.BACK, Color.RED, 1)
		data.to_mesh()
	assert_lt(Fixtures.time_ms(work), 120.0, "one car's worth of quads")


func _one_quad() -> CarMeshData:
	var data := CarMeshData.new()
	var corners := PackedVector3Array(
			[
				Vector3.ZERO,
				Vector3(1.0, 0.0, 0.0),
				Vector3(1.0, 1.0, 0.0),
				Vector3(0.0, 1.0, 0.0)
			]
	)
	data.add_quad(corners, Vector3.BACK, Color.RED, 3)
	return data
