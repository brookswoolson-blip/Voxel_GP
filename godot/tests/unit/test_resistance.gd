extends GutTest
## Checks what slows a car down.


func test_air_grows_with_the_square_of_speed() -> void:
	var car: CarState = Fixtures.car("miata")
	var slow: float = Resistance.air(car, 20.0)
	assert_almost_eq(slow, 0.5 * 1.2 * car.spec.drag_area * 400.0, 0.01)
	assert_almost_eq(Resistance.air(car, 40.0), slow * 4.0, 0.01)
	assert_almost_eq(Resistance.air(car, -20.0), -slow, 0.01)


func test_engine_braking() -> void:
	var car: CarState = Fixtures.car("miata")
	assert_almost_eq(Resistance.engine_braking(car, 0.0), 0.25, 0.0001)
	assert_almost_eq(Resistance.engine_braking(car, 500.0), 0.85, 0.0001)


func test_soft_ground_slows_and_slips() -> void:
	assert_eq(Resistance.soft_ground(TrackSurface.Kind.ASPHALT, 30.0), 0.0)
	assert_almost_eq(Resistance.soft_ground(TrackSurface.Kind.GRASS, 10.0), 3.4, 0.0001)
	assert_almost_eq(
			Resistance.soft_ground(TrackSurface.Kind.GRAVEL, 10.0), 2.1, 0.0001
	)
	assert_eq(Resistance.grip_on(TrackSurface.Kind.CURB), 1.0)
	assert_lt(Resistance.grip_on(TrackSurface.Kind.GRAVEL), 0.6)


func test_performance_of_all_of_them() -> void:
	var car: CarState = Fixtures.car("miata")
	var work: Callable = func() -> void:
		for _number: int in 1000:
			Resistance.air(car, 30.0)
			Resistance.engine_braking(car, 30.0)
			Resistance.soft_ground(TrackSurface.Kind.GRASS, 30.0)
	assert_lt(Fixtures.time_ms(work), 15.0, "a thousand cars")
