extends GutTest
## Checks speeds, lengths and lap times as the display writes them.


func test_speeds_convert() -> void:
	assert_almost_eq(Units.shown_speed(44.704, false), 100.0, 0.0001)
	assert_almost_eq(Units.shown_speed(100.0 / 3.6, true), 100.0, 0.0001)
	assert_eq(Units.speed_label(true), "KPH")
	assert_eq(Units.speed_label(false), "MPH")


func test_lengths_keep_their_decimals() -> void:
	assert_eq(Units.shown_length("4.048 mi · 14 turns", false), "4.048 mi · 14 turns")
	assert_eq(Units.shown_length("4.048 mi · 14 turns", true), "6.515 km · 14 turns")
	assert_eq(Units.shown_length("street course", true), "street course")


func test_lap_times_carry_over() -> void:
	assert_eq(Units.lap_time(83.4567), "1:23.457")
	assert_eq(Units.lap_time(59.9999), "1:00.000")
	assert_eq(Units.lap_time(0.0), "0:00.000")
	assert_eq(Units.lap_time(-1.0), "–")


func test_performance_of_lap_times() -> void:
	var work: Callable = func() -> void:
		for number: int in 1000:
			Units.lap_time(number * 0.37)
	assert_lt(Fixtures.time_ms(work), 20.0, "a thousand lap times")
