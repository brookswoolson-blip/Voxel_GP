extends GutTest
## Checks angles, smoothing, hashing and directions.


func test_angles_wrap() -> void:
	assert_almost_eq(MathUtils.wrap_angle(3.0 * PI / 2.0), -PI / 2.0, 0.00001)
	assert_almost_eq(MathUtils.wrap_angle(-5.0 * TAU + 0.3), 0.3, 0.00001)


func test_easing_starts_and_ends_level() -> void:
	assert_eq(MathUtils.ease_in_out(0.0), 0.0)
	assert_eq(MathUtils.ease_in_out(0.5), 0.5)
	assert_eq(MathUtils.ease_in_out(1.0), 1.0)
	assert_lt(MathUtils.ease_in_out(0.01), 0.001)


func test_hash_is_steady_and_spread_out() -> void:
	var total: float = 0.0
	for number: int in 1000:
		var value: float = MathUtils.hash_cell(number, number * 7 - 300)
		assert_between(value, 0.0, 1.0)
		total += value
	assert_between(total / 1000.0, 0.45, 0.55)
	assert_eq(MathUtils.hash_cell(-3, 8), MathUtils.hash_cell(-3, 8))


func test_smoothing_goes_round_the_loop() -> void:
	var spike := PackedFloat32Array([9.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	var expected := PackedFloat32Array([3.0, 3.0, 0.0, 0.0, 0.0, 3.0])
	var smooth: PackedFloat32Array = MathUtils.smooth_loop(spike, 1)
	for index: int in expected.size():
		assert_almost_eq(smooth[index], expected[index], 0.0001)


func test_loop_steps_take_the_short_way() -> void:
	assert_eq(MathUtils.loop_steps(95, 5, 100), 10)
	assert_eq(MathUtils.loop_steps(5, 95, 100), -10)
	assert_eq(MathUtils.loop_steps(20, 60, 100), 40)


func test_directions() -> void:
	assert_almost_eq(MathUtils.forward(0.0), Vector2(0.0, -1.0), Vector2.ONE * 0.0001)
	assert_almost_eq(MathUtils.right(0.0), Vector2(1.0, 0.0), Vector2.ONE * 0.0001)
	assert_almost_eq(
			MathUtils.forward(PI / 2.0), Vector2(1.0, 0.0), Vector2.ONE * 0.0001
	)
	assert_eq(MathUtils.to_world(Vector2(1.0, 2.0), 3.0), Vector3(1.0, 3.0, 2.0))


func test_performance_of_smoothing() -> void:
	var values := PackedFloat32Array()
	values.resize(7000)
	var work: Callable = func() -> void: MathUtils.smooth_loop(values, 45)
	assert_lt(Fixtures.time_ms(work), 15.0, "a whole lap, however wide the smoothing")
