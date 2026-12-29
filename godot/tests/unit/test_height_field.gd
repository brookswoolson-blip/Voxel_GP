extends GutTest
## Checks the heights the land is drawn with.

var _surface: TrackSurface = Fixtures.circuit("laguna").surface


func test_the_land_stays_under_the_road() -> void:
	var field := HeightField.new(_surface)
	for index: int in range(0, _surface.path.count, 25):
		var place: Vector2 = _surface.path.points[index]
		var node := Vector2i(
				((place + Vector2.ONE * 1024.0) / HeightField.STEP).round()
		)
		var road: float = _surface.path.heights[index]
		var land: float = field.at(node.x, node.y)
		assert_between(road - land, -0.2, 1.6, "point %d" % index)


func test_places_and_edges() -> void:
	assert_eq(HeightField.position_of(0, 0), Vector2(-1024.0, -1024.0))
	assert_eq(HeightField.position_of(256, 256), Vector2.ZERO)
	var field := HeightField.new(_surface)
	assert_eq(field.at(-5, 0), field.at(0, 0))
	assert_almost_eq(field.normal_at(9, 9).length(), 1.0, 0.0001)


func test_lowering_spares_the_road() -> void:
	var field := HeightField.new(_surface)
	var before: PackedFloat32Array = field.heights.duplicate()
	field.lower(Rect2(-1024.0, -1024.0, 2048.0, 2048.0), 3.0)
	assert_almost_eq(before[0] - field.heights[0], 3.0, 0.001)
	var place: Vector2 = _surface.path.points[100]
	var node := Vector2i(((place + Vector2.ONE * 1024.0) / HeightField.STEP).round())
	var spot: int = node.y * HeightField.NODES + node.x
	assert_eq(field.heights[spot], before[spot])


func test_performance_of_measuring() -> void:
	var work: Callable = func() -> void: HeightField.new(_surface)
	assert_lt(Fixtures.time_ms(work, 1), 3000.0, "a whole map")
