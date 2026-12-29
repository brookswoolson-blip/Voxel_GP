extends GutTest
## Checks the weather of a race and how it changes.


func test_a_clear_day_stays_dry() -> void:
	var weather := Weather.new()
	weather.set_clear_day()
	for step: int in 600:
		weather.update(1.0, step / 600.0)
	assert_eq([weather.rain, weather.wetness, weather.grip()], [0.0, 0.0, 1.0])


func test_rainy_days_come_as_often_as_they_should() -> void:
	seed(7)
	var rainy: int = 0
	for _day: int in 2000:
		var weather := Weather.new()
		weather.roll(0.3, 3)
		rainy += 1 if weather.rain > 0.0 else 0
	assert_between(rainy, 520, 680)


func test_rain_costs_grip() -> void:
	var weather := Weather.new()
	weather.roll(1.0, 3)
	assert_between(weather.rain, 0.45, 0.85)
	assert_almost_eq(weather.grip(), 1.0 - Weather.WET_LOSS * weather.wetness, 0.0001)


func test_long_races_change_and_say_so() -> void:
	seed(11)
	var changes: int = 0
	for _race: int in 40:
		var weather := Weather.new()
		watch_signals(weather)
		weather.roll(0.5, 25)
		for step: int in 1500:
			weather.update(1.0, step / 1500.0)
			assert_true(
					weather.rain >= 0.0 and weather.rain <= 1.0 and weather.cloud <= 1.0
			)
		changes += get_signal_emit_count(weather, "changed_noticeably")
	assert_gt(changes, 10)


func test_performance_of_updates() -> void:
	var weather := Weather.new()
	weather.roll(1.0, 25)
	var work: Callable = func() -> void:
		for _tick: int in 1000:
			weather.update(0.008, 0.5)
	assert_lt(Fixtures.time_ms(work), 20.0, "a thousand ticks")
