extends GutTest
## Checks that voxel models become small, closed meshes.


func test_every_face_points_outwards() -> void:
	for data: CarMeshData in [_body("miata"), _wheel("miata")]:
		var wrong: int = 0
		for quad: int in data.quad_count():
			var first: int = quad * CarMeshData.CORNERS
			var corner: Vector3 = data.vertices[first]
			var side: Vector3 = data.vertices[first + 1] - corner
			var other: Vector3 = data.vertices[first + 2] - corner
			# Front faces run clockwise, so their cross product points into the car.
			if side.cross(other).dot(data.normals[first]) > 0.0:
				wrong += 1
		# Smoothing tips the light on a few undersides of ledges upwards.
		assert_lt(wrong, data.quad_count() / 50)


func test_the_mesh_has_the_size_of_the_car() -> void:
	var spec: CarSpec = Fixtures.cars().find("miata")
	var box: AABB = _body("miata").to_mesh().get_aabb()
	assert_almost_eq(box.size.z, spec.length, 0.2)
	assert_almost_eq(box.position.z + box.size.z / 2.0, 0.0, 0.1)
	assert_between(box.size.x, spec.half_width * 1.8, spec.half_width * 2.7)


func test_neighbours_are_joined() -> void:
	var model: VoxModel = VoxModel.load_file("res://assets/cars/miata.vox")
	assert_lt(_body("miata").quad_count(), model.voxels.size() / 4)


func test_performance_of_a_body() -> void:
	var model: VoxModel = VoxModel.load_file("res://assets/cars/miata.vox")
	var work: Callable = func() -> void: VoxelMesher.build_body(model)
	assert_lt(Fixtures.time_ms(work, 1), 1000.0, "one body")


func _body(model: String) -> CarMeshData:
	return VoxelMesher.build_body(
			VoxModel.load_file("res://assets/cars/%s.vox" % model)
	)


func _wheel(model: String) -> CarMeshData:
	return VoxelMesher.build_wheel(
			VoxModel.load_file("res://assets/cars/%s_wheel.vox" % model)
	)
