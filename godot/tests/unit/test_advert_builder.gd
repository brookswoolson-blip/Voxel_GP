extends GutTest
## Checks the finished billboards and banners.


func test_a_road_course_has_both_kinds() -> void:
	var root: Node3D = autofree(_builder("ra").build())
	var tall: int = 0
	var long: int = 0
	for node: Node in root.get_children():
		if node.name == "Frames":
			continue
		var sign_node: MeshInstance3D = node
		if sign_node.visibility_range_end == AdvertBuilder.BILLBOARD_SIGHT:
			tall += 1
		else:
			long += 1
	assert_gt(tall, 8)
	assert_gt(long, 15)


func test_signs_with_the_same_picture_share_a_mesh() -> void:
	var root: Node3D = autofree(_builder("spa").build())
	var meshes: Dictionary[Mesh, bool] = {}
	for node: Node in root.get_children():
		meshes[(node as MeshInstance3D).mesh] = true
	assert_lt(meshes.size(), root.get_child_count())
	assert_lt(meshes.size(), 38)


func test_billboards_have_their_legs_in_the_ground() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var root: Node3D = autofree(_builder("ra").build())
	var frames: MeshInstance3D = root.get_node("Frames")
	var corners: PackedVector3Array = frames.mesh.surface_get_arrays(0)[
		Mesh.ARRAY_VERTEX
	]
	var first: Node3D = root.get_child(0)
	var lowest: float = INF
	for corner: Vector3 in corners:
		if corner.distance_to(first.position) < 12.0:
			lowest = minf(lowest, corner.y)
	var spot := Vector2(first.position.x, first.position.z)
	assert_lt(lowest, circuit.ground.height_at(spot) - 1.0)


func test_frames_are_closed_underneath() -> void:
	var root: Node3D = autofree(_builder("lime").build())
	var billboards: int = 0
	for node: Node in root.get_children():
		if (
				(node as MeshInstance3D).visibility_range_end
				== AdvertBuilder.BILLBOARD_SIGHT
		):
			billboards += 1
	var frames: MeshInstance3D = root.get_node("Frames")
	var normals: PackedVector3Array = frames.mesh.surface_get_arrays(0)[
		Mesh.ARRAY_NORMAL
	]
	var down: int = 0
	for normal: Vector3 in normals:
		down += 1 if normal.y < -0.99 else 0
	assert_eq(down, billboards * 2 * 4, "both bars of each frame")


func test_performance_of_a_whole_circuit() -> void:
	var work: Callable = func() -> void: _builder("spa").build().free()
	assert_lt(Fixtures.time_ms(work, 1), 6000.0, "Spa")
	var root: Node3D = autofree(_builder("spa").build())
	var corners: int = 0
	for node: Node in root.get_children():
		corners += ((node as MeshInstance3D).mesh as ArrayMesh).surface_get_array_len(0)
	assert_lt(corners, 400000, "corners in all signs")


func _builder(track_id: String) -> AdvertBuilder:
	var circuit: Circuit = Fixtures.circuit(track_id)
	return AdvertBuilder.new(circuit, WorldMaterials.new(circuit.theme))
