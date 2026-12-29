extends GutTest
## Checks that the sun is as bright whichever way light is added up.

const SUN = Color(1.0, 0.84, 0.63)
const SKY = Color(0.75, 0.73, 0.76)


func test_level_ground_is_as_bright_as_chosen() -> void:
	for height: float in [14.0, 22.0, 52.0]:
		var balance := LightBalance.new(SUN, 0.4, SKY, 0.5, height)
		var slope: float = sin(deg_to_rad(height))
		var ambient: Color = SKY.srgb_to_linear() * 0.5
		var direct: Color = SUN.srgb_to_linear() * 0.4 * slope
		var linear: Color = (
				balance.colour.srgb_to_linear() * balance.energy * slope + ambient
		)
		var chosen: Color = direct.linear_to_srgb() + ambient.linear_to_srgb()
		var shown: Color = linear.linear_to_srgb()
		for channel: int in 3:
			assert_almost_eq(shown[channel], chosen[channel], 0.002, str(height))


func test_it_takes_a_stronger_sun() -> void:
	var balance := LightBalance.new(SUN, 0.4, SKY, 0.5, 52.0)
	assert_gt(balance.energy, 0.4)
	assert_gt(balance.colour.r, balance.colour.b, "still a warm light")
	assert_almost_eq(balance.colour.r, 1.0, 0.001)


func test_no_sun_stays_dark() -> void:
	assert_almost_eq(LightBalance.new(SUN, 0.0, SKY, 0.5, 52.0).energy, 0.0, 0.001)


func test_a_sun_on_the_horizon_is_not_endless() -> void:
	assert_lt(LightBalance.new(SUN, 0.4, SKY, 0.5, 0.0).energy, 20.0)


func test_performance_of_many() -> void:
	var work: Callable = func() -> void:
		for step: int in 1000:
			LightBalance.new(SUN, 0.4, SKY, 0.5, step * 0.09)
	assert_lt(Fixtures.time_ms(work), 50.0)
