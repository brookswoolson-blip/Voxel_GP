extends GutTest
## Checks the voxel signs made from the adverts' pictures.


func test_a_sign_is_as_large_as_its_picture() -> void:
	var mesher := AdvertMesher.new("varnock_auto_parts")
	assert_eq(mesher.size(), Vector2i(192, 72))
	var box: AABB = mesher.build().get_aabb()
	assert_almost_eq(box.position, Vector3(-96.0, 0.0, 0.0), Vector3.ONE * 0.001)
	assert_almost_eq(box.size, Vector3(192.0, 72.0, 1.0), Vector3.ONE * 0.001)


func test_the_board_has_the_commonest_colour() -> void:
	var red: Color = AdvertMesher.new("varnock_auto_parts").board_colour
	assert_gt(red.r, 0.6)
	assert_lt(red.g, 0.2)


func test_raised_fronts_cover_exactly_what_is_painted() -> void:
	var mesher := AdvertMesher.new("grevlin_towing")
	var picture: Image = _picture("grevlin_towing")
	var painted: int = 0
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			painted += 0 if picture.get_pixel(x, y) == mesher.board_colour else 1
	assert_almost_eq(_front_area(mesher.build(), 1.0), float(painted), 0.5)


func test_fronts_are_seen_from_the_front() -> void:
	var arrays: Array = AdvertMesher.new("wellorra").build().surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	assert_almost_eq(normals[0], Vector3.BACK, Vector3.ONE * 0.001)
	for index: int in 4:
		# The picture's left is on the left and its top is up.
		assert_almost_eq(uvs[index].x, corners[index].x / 192.0 + 0.5, 0.001)
		assert_almost_eq(uvs[index].y, 1.0 - corners[index].y / 48.0, 0.001)


func test_sides_are_painted_like_their_pixels() -> void:
	var picture: Image = _picture("torvane_batteries")
	var mesher := AdvertMesher.new("torvane_batteries")
	var arrays: Array = mesher.build().surface_get_arrays(0)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var wrong: int = 0
	var sides: int = 0
	for first: int in range(0, normals.size(), 4):
		if absf(normals[first].z) > 0.5:
			continue
		sides += 1
		var middle: Vector2 = (uvs[first] + uvs[first + 1]) / 2.0
		var pixel := Vector2i(middle * Vector2(picture.get_size()))
		if picture.get_pixelv(pixel) == mesher.board_colour:
			wrong += 1
	assert_gt(sides, 100)
	assert_eq(wrong, 0)


func test_performance_of_the_most_detailed_signs() -> void:
	for advert: String in ["zamardos", "hessaden_tire_wheel"]:
		var work: Callable = func() -> void: AdvertMesher.new(advert).build()
		assert_lt(Fixtures.time_ms(work), 120.0, advert)
		var mesh: ArrayMesh = AdvertMesher.new(advert).build()
		assert_lt(mesh.surface_get_array_len(0), 12000, "corners of " + advert)


## An advert's picture as the game reads it.
func _picture(advert: String) -> Image:
	return load(AdvertMesher.FOLDER.path_join(advert + ".png"))


## How much of a mesh faces forward at one depth.
func _front_area(mesh: ArrayMesh, depth: float) -> float:
	var arrays: Array = mesh.surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var area: float = 0.0
	for first: int in range(0, corners.size(), 4):
		if normals[first].z > 0.9 and is_equal_approx(corners[first].z, depth):
			var across: Vector3 = corners[first + 2] - corners[first]
			area += absf(across.x * across.y)
	return area
