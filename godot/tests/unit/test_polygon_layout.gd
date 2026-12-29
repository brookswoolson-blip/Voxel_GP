extends GutTest
## Checks centrelines built from rounded corner points.


func test_a_rounded_square() -> void:
	var ground := GroundShape.new({ "type": "flat", "height": 7.0 })
	var line: Centreline = PolygonLayout.new(_square(), ground).build()
	var expected: float = 4.0 * 360.0 + TAU * 20.0
	assert_almost_eq(float(line.points.size()), expected, 6.0)
	assert_eq(line.heights[10], 7.0)
	assert_eq(line.sections[1].title, "Straight 1")


func test_corners_have_their_radius() -> void:
	var line: Centreline = PolygonLayout.new(_square(), GroundShape.new({})).build()
	for point: Vector2 in line.points:
		var from_centre: Vector2 = (point - Vector2(200.0, -200.0)).abs()
		if from_centre.x > 180.5 and from_centre.y > 180.5:
			var spoke: float = from_centre.distance_to(Vector2(180.0, 180.0))
			assert_almost_eq(spoke, 20.0, 0.3)


func test_performance_of_interlagos() -> void:
	var track: TrackDefinition = Fixtures.tracks().find("dsm")
	var ground := GroundShape.new(track.ground)
	var work: Callable = func() -> void: PolygonLayout.new(track.shape, ground).build()
	assert_lt(Fixtures.time_ms(work), 100.0, "the streets of Des Moines")


func _square() -> Dictionary:
	var corners: Array[Dictionary] = []
	var places: Array[Vector2] = [
		Vector2(0, 0), Vector2(400, 0), Vector2(400, 400), Vector2(0, 400)
	]
	for number: int in 4:
		corners.append(
				{
					"x": places[number].x,
					"y": places[number].y,
					"radius": 20.0,
					"name": "Corner " + str(number + 1),
					"exit_name": "Straight " + str(number + 1)
				}
		)
	return { "corners": corners, "scale": 1.0 }
