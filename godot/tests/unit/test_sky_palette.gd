extends GutTest
## Checks how the light is blended.

var _palette := SkyPalette.new()


func test_whole_times_match_the_file() -> void:
	var looks: Dictionary = JsonFile.read(SkyPalette.PATH)["haze"]
	for time: int in 3:
		var expected: Color = JsonFile.to_colour(looks[SkyPalette.TIMES[time]])
		_assert_same(_palette.haze(time, 0.0), expected)
		_assert_same(_palette.haze(time, 1.0), JsonFile.to_colour(looks["overcast"]))


func test_between_times_is_between() -> void:
	var middle: Color = _palette.sunlight(0.5, 0.0)
	var expected: Color = _palette.sunlight(0.0, 0.0).lerp(
			_palette.sunlight(1.0, 0.0), 0.5
	)
	_assert_same(middle, expected)
	var energy: float = _palette.light_figure("energy", 0.5, 0.0)
	var dawn: float = _palette.light_figure("energy", 0.0, 0.0)
	assert_almost_eq(
			energy, (dawn + _palette.light_figure("energy", 1.0, 0.0)) / 2.0, 0.0001
	)


func test_day_is_blue_above() -> void:
	var top: Color = _palette.sky(0.0, 1.0, 0.0)
	assert_gt(top.b, top.r)
	assert_ne(top, _palette.sky(1.0, 1.0, 0.0))


func test_performance_of_a_whole_sky() -> void:
	var work: Callable = func() -> void:
		for number: int in 60:
			_palette.sky(number / 60.0, 0.7, 0.4)
	assert_lt(Fixtures.time_ms(work), 15.0, "sixty colours")


func _assert_same(one: Color, other: Color) -> void:
	assert_true(one.is_equal_approx(other), "%s and %s" % [one, other])
