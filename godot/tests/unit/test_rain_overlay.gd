extends GutTest
## Checks the streaks of rain.


func test_dry_weather_has_no_drops() -> void:
	var rain: RainOverlay = add_child_autofree(RainOverlay.new())
	rain.fall(0.0, 30.0, 0.016)
	assert_false(rain.visible)


func test_drops_follow_the_rain_and_stay_in_view() -> void:
	var rain: RainOverlay = add_child_autofree(RainOverlay.new())
	for _frame: int in 100:
		rain.fall(0.5, 40.0, 0.016)
	assert_true(rain.visible)
	assert_eq(rain._drops.size(), RainOverlay.MOST_DROPS / 2)
	for drop: Vector3 in rain._drops:
		assert_between(drop.x, 0.0, 1.0)
		assert_between(drop.y, -0.1, 1.0)
	await wait_process_frames(2)


func test_performance_of_heavy_rain() -> void:
	var rain: RainOverlay = add_child_autofree(RainOverlay.new())
	var work: Callable = func() -> void: rain.fall(1.0, 40.0, 0.016)
	assert_lt(Fixtures.time_ms(work), 3.0, "one frame")
