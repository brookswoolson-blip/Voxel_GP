extends GutTest
## Checks reading MagicaVoxel files.


func test_reads_a_small_model() -> void:
	var model := VoxModel.new(_file(Vector3i(2, 3, 4), [[1, 2, 3, 7], [0, 0, 0, 9]]))
	assert_eq(model.size, Vector3i(2, 3, 4))
	assert_eq(model.at(1, 2, 3), 7)
	assert_eq(model.at(0, 0, 0), 9)
	assert_eq(model.at(1, 1, 1), 0)
	assert_eq(model.at(-1, 0, 0), 0, "outside is empty")
	assert_eq(model.at(2, 0, 0), 0, "outside is empty")


func test_other_files_are_refused() -> void:
	VoxModel.new("not a voxel model at all".to_ascii_buffer())
	assert_push_error("MagicaVoxel")


func test_every_car_has_voxels() -> void:
	for spec: CarSpec in Fixtures.cars().cars:
		var model: VoxModel = VoxModel.load_file(
				"res://assets/cars/%s.vox" % spec.model
		)
		assert_gt(model.voxels.size(), 4000, spec.id)
		assert_almost_eq(
				model.size.x * CarMaterials.shared().voxel_size, spec.length, 0.3
		)


func test_performance_of_loading() -> void:
	var work: Callable = func() -> void:
		VoxModel.load_file("res://assets/cars/miata.vox")
	assert_lt(Fixtures.time_ms(work), 120.0, "one body")


func _file(size: Vector3i, voxels: Array[Array]) -> PackedByteArray:
	var content := StreamPeerBuffer.new()
	content.put_data("SIZE".to_ascii_buffer())
	for number: int in [12, 0, size.x, size.y, size.z]:
		content.put_32(number)
	content.put_data("XYZI".to_ascii_buffer())
	for number: int in [4 + voxels.size() * 4, 0, voxels.size()]:
		content.put_32(number)
	for voxel: Array in voxels:
		for number: int in voxel:
			content.put_8(number)
	var file := StreamPeerBuffer.new()
	file.put_data("VOX ".to_ascii_buffer())
	file.put_32(150)
	file.put_data("MAIN".to_ascii_buffer())
	file.put_32(0)
	file.put_32(content.get_size())
	file.put_data(content.data_array)
	return file.data_array
