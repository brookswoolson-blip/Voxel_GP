extends GutTest
## Checks the meshes of the land.


func test_squares_cover_the_map() -> void:
	var circuit: Circuit = Fixtures.circuit("iowa")
	var builder := TerrainBuilder.new(HeightField.new(circuit.surface), circuit.ground)
	var root: Node3D = autofree(builder.build(StandardMaterial3D.new()))
	assert_eq(root.get_child_count(), TerrainBuilder.SQUARES ** 2)
	var all := AABB()
	for square: MeshInstance3D in root.get_children():
		all = all.merge(square.mesh.get_aabb())
	assert_almost_eq(all.size.x, GroundGrid.MAP_SIZE, 1.0)
	assert_almost_eq(all.size.z, GroundGrid.MAP_SIZE, 1.0)


func test_outskirts_reach_the_horizon() -> void:
	var circuit: Circuit = Fixtures.circuit("iowa")
	var builder := TerrainBuilder.new(HeightField.new(circuit.surface), circuit.ground)
	var outskirts: MeshInstance3D = autofree(builder.build_outskirts(Color.GREEN))
	assert_gte(outskirts.mesh.get_aabb().size.x, TerrainBuilder.OUTSKIRTS)


func test_performance_of_building() -> void:
	var circuit: Circuit = Fixtures.circuit("iowa")
	var builder := TerrainBuilder.new(HeightField.new(circuit.surface), circuit.ground)
	var work: Callable = func() -> void: builder.build(null).free()
	assert_lt(Fixtures.time_ms(work, 1), 3000.0, "a whole map")
