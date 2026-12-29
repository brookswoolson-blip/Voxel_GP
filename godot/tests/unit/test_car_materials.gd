extends GutTest
## Checks how each voxel material looks.


func test_the_first_entry_is_empty() -> void:
	var materials: CarMaterials = CarMaterials.shared()
	assert_eq(materials.names[0], "")
	assert_almost_eq(materials.voxel_size, 0.05, 0.05)
	assert_eq(materials, CarMaterials.shared())


func test_paint_lights_and_glass_differ() -> void:
	var materials: CarMaterials = CarMaterials.shared()
	var palette := PackedColorArray()
	palette.resize(256)
	palette.fill(Color(0.2, 0.4, 0.6))
	for number: int in range(1, materials.names.size()):
		var part: String = materials.names[number]
		var look: Color = materials.look(number, palette)
		var expected: float = CarMaterials.DULL
		if CarMaterials.PAINT_SHADES.has(part):
			expected = CarMaterials.PAINT
		elif part in CarMaterials.LIGHTS:
			expected = CarMaterials.LIGHT
		elif part in CarMaterials.SHINY_PARTS:
			expected = CarMaterials.SHINY
		assert_almost_eq(look.a, expected, 0.001, part)


func test_performance_of_looks() -> void:
	var materials: CarMaterials = CarMaterials.shared()
	var palette := PackedColorArray()
	palette.resize(256)
	var work: Callable = func() -> void:
		for _number: int in 5000:
			materials.look(1, palette)
	assert_lt(Fixtures.time_ms(work), 25.0, "one car's worth of quads")
