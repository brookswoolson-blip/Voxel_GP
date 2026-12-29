extends GutTest
## Checks the title picture.


func test_any_key_goes_on() -> void:
	var splash: SplashScreen = add_child_autofree(SplashScreen.new())
	watch_signals(splash)
	splash._input(InputEventMouseMotion.new())
	assert_signal_not_emitted(splash, "dismissed")
	var press := InputEventKey.new()
	press.keycode = KEY_SPACE
	splash._input(press)
	assert_signal_not_emitted(splash, "dismissed", "letting go doesn't count")
	press.pressed = true
	splash._input(press)
	assert_signal_emitted(splash, "dismissed")


func test_performance_of_showing() -> void:
	var work: Callable = func() -> void: SplashScreen.new().free()
	work.call()
	assert_lt(Fixtures.time_ms(work), 20.0, "once the picture is loaded")
