extends GutTest
## Checks the way from latitudes and longitudes to metres.


func test_the_origin_is_nowhere_else() -> void:
	assert_eq(_downtown().locate(41.5865, -93.6255), Vector2.ZERO)


func test_distances_are_real() -> void:
	# A minute of latitude is a nautical mile; one of longitude is shorter by the cosine.
	var place: Vector2 = _downtown().locate(41.5865 + 1.0 / 60.0, -93.6255 + 1.0 / 60.0)
	assert_almost_eq(place, Vector2(1387.7, 1852.2), Vector2.ONE * 1.0)


func test_performance_of_many_places() -> void:
	var origin: MapOrigin = _downtown()
	var work: Callable = func() -> void:
		for number: int in 10000:
			origin.locate(41.58 + number * 0.000001, -93.62)
	assert_lt(Fixtures.time_ms(work), 30.0)


func _downtown() -> MapOrigin:
	return MapOrigin.new({ "latitude": 41.5865, "longitude": -93.6255 })
