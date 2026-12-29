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


func test_a_prism_has_walls_facing_out_and_a_roof() -> void:
	var outline: PackedVector2Array = [
		Vector2(0, 0),
		Vector2(9, 0),
		Vector2(9, 4),
		Vector2(4, 4),
		Vector2(4, 9),
		Vector2(0, 9)
	]
	for turn: int in 2:
		var mesh := MeshBuilder.new()
		mesh.add_prism(outline, 1.0, 6.0, Color.RED)
		var arrays: Array = mesh.build(null).surface_get_arrays(0)
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		assert_eq(spots.size(), 6 * 4 + 6)
		for wall: int in 6:
			var middle: Vector3 = (spots[wall * 4] + spots[wall * 4 + 1]) / 2.0
			var ahead: Vector3 = middle + normals[wall * 4] * 0.1
			var is_in: bool = Geometry2D.is_point_in_polygon(
					Vector2(ahead.x, ahead.z), outline
			)
			assert_false(is_in, "wall %d" % wall)
		assert_almost_eq(normals[-1], Vector3.UP, Vector3.ONE * 0.001)
		assert_eq(arrays[Mesh.ARRAY_INDEX].size(), 6 * 6 + 4 * 3)
		outline.reverse()


func test_adding_a_turned_mesh() -> void:
	var part := MeshBuilder.new()
	part.add_box(Vector3.ZERO, Vector3(2.0, 3.0, 4.0), Color.RED)
	var whole := MeshBuilder.new()
	whole.add_mesh(
			part, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(10.0, 0.0, 0.0))
	)
	whole.add_mesh(part, Transform3D.IDENTITY)
	var box: AABB = whole.build(null).get_aabb()
	assert_almost_eq(box.end, Vector3(14.0, 3.0, 4.0), Vector3.ONE * 0.01)
	assert_almost_eq(box.position, Vector3(0.0, 0.0, -2.0), Vector3.ONE * 0.01)


func test_performance_of_boxes() -> void:
	var work: Callable = func() -> void:
		var mesh := MeshBuilder.new()
		for _number: int in 500:
			mesh.add_box(Vector3.ZERO, Vector3.ONE, Color.RED)
		mesh.build(null)
	assert_lt(Fixtures.time_ms(work), 100.0, "five hundred boxes")
