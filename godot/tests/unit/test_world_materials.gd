extends GutTest
## Checks the materials of the scenery.


func test_colours() -> void:
	var materials := WorldMaterials.new(Fixtures.circuit("ra").theme)
	assert_eq(materials.colour("wall"), JsonFile.to_colour(materials.colours["wall"]))
	assert_eq(WorldMaterials.to_vector([255, 0, 51]), Vector3(1.0, 0.0, 0.2))


func test_road_knows_its_track() -> void:
	var path: TrackPath = Fixtures.circuit("iowa").path
	var road: ShaderMaterial = WorldMaterials.new(Fixtures.circuit("iowa").theme).road(
			path
	)
	assert_eq(road.get_shader_parameter("half_width"), 9.0)
	assert_eq(road.get_shader_parameter("lap_length"), path.length)


func test_terrain_has_a_colour_for_every_kind_of_ground() -> void:
	var materials := WorldMaterials.new(Fixtures.circuit("ra").theme)
	var terrain: ShaderMaterial = materials.terrain(GroundMap.new())
	var kinds: PackedVector3Array = terrain.get_shader_parameter("kind_colours")
	assert_eq(kinds.size(), GroundMap.Kind.size())


func test_performance_of_making_all() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var work: Callable = func() -> void:
		var materials := WorldMaterials.new(circuit.theme)
		materials.road(circuit.path)
		materials.building()
		materials.fence()
		materials.painted()
	assert_lt(Fixtures.time_ms(work), 30.0, "one set of materials")
