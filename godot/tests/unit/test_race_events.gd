extends GutTest
## Checks that what happens in a race is passed on.


func test_everything_is_passed_on() -> void:
	var events := RaceEvents.new()
	var car: CarState = Fixtures.car("miata")
	watch_signals(events)
	events.make_sound(&"car_tap", Vector2(1.0, 2.0), 0.5)
	events.post_note("Rain is starting")
	events.flash_message("GO!")
	events.report_dent(car)
	assert_signal_emitted_with_parameters(
			events, "sound_made", [&"car_tap", Vector2(1.0, 2.0), 0.5]
	)
	assert_signal_emitted_with_parameters(
			events, "note_posted", ["Rain is starting", 1]
	)
	assert_signal_emitted_with_parameters(events, "message_flashed", ["GO!"])
	assert_signal_emitted_with_parameters(events, "car_dented", [car])


func test_performance_of_passing_on() -> void:
	var events := RaceEvents.new()
	var work: Callable = func() -> void:
		for _number: int in 1000:
			events.make_sound(&"car_tap", Vector2.ZERO, 0.5)
	assert_lt(Fixtures.time_ms(work), 10.0, "a thousand sounds")
