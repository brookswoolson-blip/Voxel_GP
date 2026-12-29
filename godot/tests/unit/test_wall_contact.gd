extends GutTest
## Checks that walls stop cars, turn them and slow them.

const TICK = 1.0 / 120.0
var _circuit: Circuit = Fixtures.circuit("dsm")


func test_the_open_road_is_clear() -> void:
	var walls := WallContact.new(_circuit.surface, RaceEvents.new())
	var car: CarState = _car(0.0, 0.0)
	assert_eq(walls.find_touch(car, car.position), WallContact.NOWHERE)
	walls.move(car, car.position + car.forward())
	assert_almost_eq(
			car.position, _circuit.path.points[40] + car.forward(), Vector2.ONE * 0.01
	)


func test_head_on_stops_the_car_at_the_wall() -> void:
	var events := RaceEvents.new()
	watch_signals(events)
	var car: CarState = _car(3.0, PI / 2.0)
	_drive_on(car, events)
	assert_lt(car.speed, 1.0)
	assert_signal_emitted(events, "sound_made")
	var side: float = _circuit.path.side_of(car.position, car.index)
	assert_lt(side, _circuit.path.definition.half_width)


func test_a_glancing_hit_turns_along_the_wall() -> void:
	var car: CarState = _car(4.0, 0.3)
	_drive_on(car, RaceEvents.new())
	assert_gt(car.speed, 15.0)
	var turned: float = MathUtils.wrap_angle(car.heading - _circuit.path.headings[40])
	assert_lt(absf(turned), 0.15)
	assert_gt(car.spark_time, 0.0)


func test_ghosts_pass_through() -> void:
	var walls := WallContact.new(_circuit.surface, RaceEvents.new())
	var car: CarState = _car(0.0, 0.0)
	car.is_ghost = true
	var beyond: Vector2 = _circuit.path.point_beside(40, 12.0)
	walls.move(car, beyond)
	assert_eq(car.position, beyond)


func test_performance_against_a_wall() -> void:
	var walls := WallContact.new(_circuit.surface, RaceEvents.new())
	var car: CarState = _car(4.0, 0.3)
	var work: Callable = func() -> void:
		for _tick: int in 200:
			walls.move(car, car.position + car.right() * 0.2)
	assert_lt(Fixtures.time_ms(work), 250.0, "two hundred ticks of scraping")


func _car(side: float, turned: float) -> CarState:
	var car: CarState = Fixtures.car_on("miata", _circuit, 40, side, 25.0)
	car.heading += turned
	return car


func _drive_on(car: CarState, events: RaceEvents) -> void:
	var walls := WallContact.new(_circuit.surface, events)
	for _tick: int in 60:
		walls.move(car, car.position + car.forward() * car.speed * TICK)
		car.wall_pause = maxf(0.0, car.wall_pause - TICK)
