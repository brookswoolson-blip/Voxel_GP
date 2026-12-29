extends GutTest
## Checks that the sky keeps up with the weather.


func test_rain_brings_the_haze_closer() -> void:
	var sky: SkyView = add_child_autofree(SkyView.new())
	var weather := Weather.new()
	weather.set_clear_day()
	sky.show_weather(weather)
	var environment: Environment = (sky.get_child(0) as WorldEnvironment).environment
	var clear: float = environment.fog_depth_end
	weather.rain = 0.8
	weather.cloud = 1.0
	sky.show_weather(weather)
	assert_lt(environment.fog_depth_end, clear - 100.0)


func test_updates_wait_for_the_pause() -> void:
	var sky: SkyView = add_child_autofree(SkyView.new())
	var environment: Environment = (sky.get_child(0) as WorldEnvironment).environment
	var weather := Weather.new()
	weather.set_clear_day()
	sky.follow(weather, 0.1)
	var before: float = environment.fog_depth_end
	weather.cloud = 1.0
	sky.follow(weather, 0.1)
	assert_eq(environment.fog_depth_end, before)
	sky.follow(weather, SkyView.UPDATE_PAUSE)
	assert_ne(environment.fog_depth_end, before)


func test_performance_of_an_update() -> void:
	var sky: SkyView = add_child_autofree(SkyView.new())
	var weather := Weather.new()
	var work: Callable = func() -> void: sky.show_weather(weather)
	assert_lt(Fixtures.time_ms(work), 5.0, "one update")
