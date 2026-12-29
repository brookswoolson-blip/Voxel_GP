extends GutTest
## Checks what the CPU drivers know about a circuit.


func test_line_and_speeds_cover_the_lap() -> void:
	var guide: DriverGuide = Fixtures.guide("ra", "arcade")
	assert_eq(guide.line.size(), guide.path.count)
	assert_eq(guide.speeds.size(), guide.path.count)
	assert_eq(guide.line, RacingLine.from_bends(guide.path))


func test_slowest_ahead_goes_over_the_line() -> void:
	var guide: DriverGuide = Fixtures.guide("ra", "arcade")
	var count: int = guide.path.count
	var expected: float = INF
	for step: int in 401:
		expected = minf(expected, guide.speeds[(count - 100 + step) % count])
	assert_almost_eq(guide.slowest_ahead(count - 100, 400), expected, 0.5)


func test_performance_of_slowest_ahead() -> void:
	var guide: DriverGuide = Fixtures.guide("ra", "arcade")
	var work: Callable = func() -> void:
		for index: int in 100:
			guide.slowest_ahead(index, 200)
	assert_lt(Fixtures.time_ms(work), 40.0, "a hundred looks ahead")
