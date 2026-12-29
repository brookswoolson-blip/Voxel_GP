extends GutTest
## Checks a car's condition and directions.


func test_a_fresh_car() -> void:
	var car: CarState = Fixtures.car("miata", true)
	assert_eq(car.fuel, car.spec.fuel_capacity)
	assert_almost_eq(car.mass(), car.spec.dry_mass + car.fuel, 0.001)
	assert_eq(car.rpm, car.spec.idle_rpm)
	assert_true(car.title.begins_with("You"))
	assert_false(car.is_out())


func test_velocity() -> void:
	var car: CarState = Fixtures.car("miata")
	car.stand_at(Vector2(5.0, 6.0), PI / 2.0, 12)
	car.speed = 10.0
	car.side_speed = 2.0
	assert_almost_eq(car.velocity(), Vector2(10.0, 2.0), Vector2.ONE * 0.0001)


func test_harder_opponents_are_faster() -> void:
	var entry := CarEntry.new(Fixtures.cars().find("miata"), 0)
	var quick := CarState.new(entry, false, 1.1)
	assert_almost_eq(quick.top_speed, entry.spec.top_speed * 1.1, 0.001)
	assert_almost_eq(quick.wheel_power, entry.spec.wheel_power * 1.331, 1.0)
	assert_almost_eq(quick.lateral_grip, entry.spec.lateral_grip * 1.21, 0.001)


func test_electric_cars_reach_their_redline() -> void:
	var car: CarState = Fixtures.car("nevera")
	assert_almost_eq(Drivetrain.rpm_at(car, car.top_speed, 0), car.spec.redline, 1.0)


func test_wet_grip() -> void:
	var car: CarState = Fixtures.car("miata")
	car.dry_grip = 1.0
	car.set_wet_grip(0.64)
	assert_almost_eq(car.corner_factor, 0.8, 0.0001)


func test_performance_of_directions() -> void:
	var car: CarState = Fixtures.car("miata")
	var work: Callable = func() -> void:
		for _number: int in 1000:
			car.velocity()
	assert_lt(Fixtures.time_ms(work), 10.0, "a thousand velocities")
