extends GutTest
## Checks the curves and colours of dashboards.


func test_a_curve_starts_and_ends_where_it_should() -> void:
	var curve: PackedVector2Array = DashShapes.curve(
			Vector2.ZERO, Vector2(5, 10), Vector2(10, 0)
	)
	assert_eq(curve[0], Vector2.ZERO)
	assert_eq(curve[-1], Vector2(10.0, 0.0))
	assert_almost_eq(
			curve[DashShapes.CURVE_POINTS / 2], Vector2(5, 5), Vector2.ONE * 0.001
	)


func test_an_ellipse() -> void:
	var whole: PackedVector2Array = DashShapes.ellipse(Vector2(1, 1), Vector2(4, 2))
	assert_eq(whole.size(), DashShapes.ROUND_POINTS, "the first point isn't repeated")
	for point: Vector2 in whole:
		assert_almost_eq(
				((point - Vector2(1, 1)) / Vector2(4, 2)).length(), 1.0, 0.0001
		)
	assert_eq(DashShapes.ellipse(Vector2.ZERO, Vector2.ONE, 0.0, PI).size(), 41)


func test_shades_stop_at_white() -> void:
	assert_eq(DashShapes.shade([255, 128, 0], 2.0), Color(1.0, 1.0, 0.0))
	assert_almost_eq(DashShapes.shade([100, 100, 100], 0.5).r, 50.0 / 255.0, 0.001)


func test_performance_of_shapes() -> void:
	var work: Callable = func() -> void:
		for _number: int in 40:
			DashShapes.ellipse(Vector2.ZERO, Vector2.ONE)
	assert_lt(Fixtures.time_ms(work), 10.0, "more than one dashboard needs")
