extends GutTest
## Checks the keys and buttons and what they ask of the car.


func before_all() -> void:
	InputBindings.register()


func after_each() -> void:
	for action: StringName in [&"accelerate", &"brake", &"steer_left", &"steer_right"]:
		Input.action_release(action)


func test_every_action_has_its_keys() -> void:
	for action: StringName in InputBindings.KEYS:
		assert_true(InputMap.has_action(action), action)
		assert_true(
				(
						InputMap.action_get_events(action).size()
						>= InputBindings.KEYS[action].size()
				)
		)


func test_registering_twice_changes_nothing() -> void:
	var before: int = InputMap.action_get_events(&"accelerate").size()
	InputBindings.register()
	assert_eq(InputMap.action_get_events(&"accelerate").size(), before)


func test_keys_drive_the_car() -> void:
	Input.action_press(&"accelerate")
	Input.action_press(&"steer_left")
	var input: DriverInput = InputBindings.read_driver(false)
	assert_eq(input.throttle, 1.0)
	assert_eq(input.brake, 0.0)
	assert_eq(input.steer, -1.0)
	assert_false(input.is_analog)


func test_dead_zone() -> void:
	assert_eq(InputBindings.past_dead_zone(0.1, 0.12), 0.0)
	assert_eq(InputBindings.past_dead_zone(-1.0, 0.12), -1.0)
	assert_almost_eq(InputBindings.past_dead_zone(0.56, 0.12), 0.5, 0.0001)


func test_performance_of_reading() -> void:
	var work: Callable = func() -> void:
		for _number: int in 1000:
			InputBindings.read_driver(false)
	assert_lt(Fixtures.time_ms(work), 25.0, "a thousand readings")
