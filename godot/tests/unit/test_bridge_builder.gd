extends GutTest
## Checks the bridges over the river.

var _circuit: Circuit = Fixtures.circuit("dsm")


func test_decks_lie_just_below_the_road() -> void:
	var path: TrackPath = _circuit.path
	var node: MeshInstance3D = _build([])
	var spots: PackedVector3Array = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert_gt(spots.size(), 500)
	for number: int in range(0, spots.size(), 7):
		var place := Vector2(spots[number].x, spots[number].z)
		var index: int = path.nearest_anywhere(place)
		assert_lt(spots[number].y, path.heights[index], "under the road")
		assert_lt(place.distance_to(path.points[index]), 8.0, "no wider than its walls")


func test_other_bridges_reach_from_bank_to_bank() -> void:
	var alone: AABB = _build([]).mesh.get_aabb()
	var line: Array = [[613, 87], [754, 127]]
	var both: AABB = _build([{ "width": 10.0, "line": line }]).mesh.get_aabb()
	assert_gt(both.size.z, alone.size.z + 80.0)
	for end: Array in line:
		var place: Vector2 = _circuit.path.from_layout(Vector2(end[0], end[1]))
		assert_gt(_circuit.ground.height_at(place), 1.0, "ends on a bank")


func test_a_circuit_without_bridges() -> void:
	var builder := BridgeBuilder.new(Fixtures.circuit("ra"), Color.GRAY, Color.BLACK)
	var node: MeshInstance3D = autofree(builder.build([], null))
	assert_eq(node.mesh.get_surface_count(), 0)


func test_performance_of_all_bridges() -> void:
	var others: Array = SceneryPlan.new(_circuit.path).town["bridges"]
	var work: Callable = func() -> void:
		BridgeBuilder.new(_circuit, Color.GRAY, Color.BLACK).build(others, null).free()
	assert_lt(Fixtures.time_ms(work), 40.0)


func _build(others: Array) -> MeshInstance3D:
	var builder := BridgeBuilder.new(_circuit, Color.GRAY, Color.BLACK)
	return autofree(builder.build(others, null))
