extends GutTest
## Checks the keys and buttons and what they ask of the car.


func before_all() -> void:
	InputBindings.register()


func after_each() -> void:
	for action: StringName in [&"accelerate", &"brake", &"steer_left", &"steer_right"]:
		Input.action_release(action)
	for axis: JoyAxis in [
		JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_RIGHT
	]:
		_push(axis, 0.0)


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


func test_a_stick_at_rest_does_not_steer() -> void:
	for rest: float in [0.06, 0.11, 0.1533, -0.23]:
		_push(JOY_AXIS_LEFT_X, rest)
		assert_eq(InputBindings.read_driver(true).steer, 0.0, str(rest))
	_push(JOY_AXIS_LEFT_X, 0.3)
	assert_between(InputBindings.read_driver(true).steer, 0.03, 0.06, "starts gently")
	_push(JOY_AXIS_LEFT_X, 1.0)
	assert_eq(InputBindings.read_driver(true).steer, 1.0)


func test_softening_keeps_the_ends_and_the_sides() -> void:
	for softness: float in [0.0, 0.4, 1.0]:
		assert_eq(InputBindings.soften(0.0, softness), 0.0)
		assert_eq(InputBindings.soften(1.0, softness), 1.0)
		assert_eq(InputBindings.soften(-1.0, softness), -1.0)
	assert_eq(InputBindings.soften(0.5, 0.0), 0.5, "no softness changes nothing")
	assert_almost_eq(InputBindings.soften(0.5, 0.4), 0.35, 0.0001)
	assert_almost_eq(InputBindings.soften(-0.5, 0.4), -0.35, 0.0001, "both sides alike")


func test_more_stick_always_steers_more() -> void:
	var dead_zone: float = InputBindings.tuning()["steer_dead_zone"]
	var before: float = 0.0
	for step: int in range(25, 101):
		var stick: float = step / 100.0
		_push(JOY_AXIS_LEFT_X, stick)
		var steer: float = InputBindings.read_driver(true).steer
		assert_gt(steer, before, "more at %.2f" % stick)
		if step < 100:
			assert_lt(steer, InputBindings.past_dead_zone(stick, dead_zone), "gentler")
		before = steer


func test_the_pedals_and_the_camera_are_not_softened() -> void:
	_push(JOY_AXIS_TRIGGER_RIGHT, 0.525)
	assert_almost_eq(InputBindings.read_driver(true).throttle, 0.5, 0.001)
	_push(JOY_AXIS_RIGHT_X, 0.6326)
	assert_almost_eq(InputBindings.read_look(true).x, 0.5, 0.001)


func test_dead_zones_are_microsofts() -> void:
	assert_almost_eq(InputBindings.tuning()["steer_dead_zone"], 7849 / 32767.0, 0.0001)
	assert_almost_eq(InputBindings.tuning()["look_dead_zone"], 8689 / 32767.0, 0.0001)


func test_the_right_stick_looks() -> void:
	_push(JOY_AXIS_RIGHT_X, 0.18)
	_push(JOY_AXIS_RIGHT_Y, -0.18)
	assert_eq(InputBindings.read_look(true), Vector2.ZERO, "inside the round dead zone")
	_push(JOY_AXIS_RIGHT_X, 1.0)
	_push(JOY_AXIS_RIGHT_Y, 0.0)
	assert_almost_eq(InputBindings.read_look(true), Vector2.RIGHT, Vector2.ONE * 0.001)
	assert_eq(InputBindings.read_look(false), Vector2.ZERO, "only with the controller")


func test_performance_of_reading() -> void:
	var work: Callable = func() -> void:
		for _number: int in 1000:
			InputBindings.read_driver(false)
	assert_lt(Fixtures.time_ms(work), 25.0, "a thousand readings")


func test_performance_of_reading_the_controller() -> void:
	var work: Callable = func() -> void:
		for _number: int in 1000:
			InputBindings.read_driver(true)
	assert_lt(Fixtures.time_ms(work), 25.0, "a thousand readings")


## Move one axis of the controller.
func _push(axis: JoyAxis, value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = value
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
