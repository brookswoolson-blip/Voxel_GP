extends GutTest
## Checks what a driver asks for.


func test_values_are_kept() -> void:
	var input := DriverInput.new(0.4, 0.1, -0.5, true)
	assert_eq([input.throttle, input.brake, input.steer], [0.4, 0.1, -0.5])
	assert_true(input.is_analog)
	assert_false(input.is_held)


func test_a_held_car_brakes() -> void:
	var held: DriverInput = DriverInput.held()
	assert_true(held.is_held)
	assert_eq(held.throttle, 0.0)
	assert_eq(held.brake, 1.0)


func test_performance_of_making_inputs() -> void:
	var work: Callable = func() -> void:
		for _number: int in 1800:
			DriverInput.new(1.0, 0.0, 0.2)
	assert_lt(Fixtures.time_ms(work), 15.0, "a second of fifteen cars")
