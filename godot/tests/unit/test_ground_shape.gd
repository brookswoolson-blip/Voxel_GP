extends GutTest
## Checks each way a circuit's land can be described.


func test_nothing_described_is_level() -> void:
	var shape := GroundShape.new({})
	assert_false(shape.is_described())
	assert_eq(shape.height_at(Vector2(100.0, 50.0)), 0.0)


func test_flat() -> void:
	var shape := GroundShape.new({ "type": "flat", "height": 12.0 })
	assert_true(shape.is_described())
	assert_eq(shape.height_at(Vector2(100.0, 50.0)), 12.0)


func test_ramp_climbs_from_one_corner_to_the_other() -> void:
	var shape := GroundShape.new(
			{
				"type": "ramp",
				"height": 8.0,
				"x_from": 0.0,
				"x_to": 100.0,
				"y_from": 0.0,
				"y_to": 100.0
			}
	)
	assert_eq(shape.height_at(Vector2(-5.0, 50.0)), 0.0)
	assert_almost_eq(shape.height_at(Vector2(50.0, 100.0)), 4.0, 0.0001)
	assert_eq(shape.height_at(Vector2(200.0, 200.0)), 8.0)


func test_surveyed_land() -> void:
	var file: String = "res://data/terrain/dsm.json"
	var shape := GroundShape.new({ "type": "surveyed", "file": file })
	var hill: float = shape.height_at(Vector2(88.0, 768.0))
	var river: float = shape.height_at(Vector2(640.0, 230.0))
	# The survey has 5th and Crocker 28 metres above the river.
	assert_almost_eq(hill - river, 28.0, 1.5)


func test_points_are_blended() -> void:
	var known: Array = [[0.0, 0.0, 10.0], [1000.0, 0.0, 20.0]]
	var shape := GroundShape.new({ "type": "points", "points": known })
	assert_almost_eq(shape.height_at(Vector2(500.0, 0.0)), 15.0, 0.0001)
	assert_lt(shape.height_at(Vector2.ZERO), 10.1)


func test_waves() -> void:
	var shape := GroundShape.new({ "type": "waves", "x": [0.01, 3.0], "y": [0.02, 2.0] })
	assert_almost_eq(shape.height_at(Vector2(PI * 50.0, 0.0)), 5.0, 0.0001)


func test_performance_of_heights() -> void:
	var known: Array = [[0.0, 0.0, 10.0], [1000.0, 0.0, 20.0], [50.0, 90.0, 5.0]]
	var shape := GroundShape.new({ "type": "points", "points": known })
	var work: Callable = func() -> void:
		for number: int in 5000:
			shape.height_at(Vector2(number, 40.0))
	assert_lt(Fixtures.time_ms(work), 60.0, "heights for a whole lap")
