extends GutTest
## Checks one tick of driving: wheel, ground, height, lean and progress.

const TICK = 1.0 / 120.0
var _circuit: Circuit = Fixtures.circuit("ra")


func test_driving_covers_ground() -> void:
	var car: CarState = Fixtures.car_on("fiero_v8", _circuit, 200, 0.0, 30.0)
	_drive(car, DriverInput.new(1.0, 0.0, 0.0), 120)
	assert_gt(car.speed, 30.0)
	assert_almost_eq(car.travelled, 32.0, 2.0)
	assert_almost_eq(car.progress, car.travelled / _circuit.path.spacing, 2.0)
	assert_eq(car.index, 200 + int(car.progress))
	assert_almost_eq(car.height, _circuit.path.heights[car.index], 0.1)


func test_the_wheel_turns_gradually() -> void:
	var car: CarState = Fixtures.car_on("fiero_v8", _circuit, 200, 0.0, 30.0)
	_drive(car, DriverInput.new(0.0, 0.0, 1.0), 6)
	assert_almost_eq(car.steer, CarMotion.KEY_RATE * TICK * 6.0, 0.0001)
	_drive(car, DriverInput.new(0.0, 0.0, 1.0), 60)
	assert_eq(car.steer, 1.0)
	assert_gt(MathUtils.wrap_angle(car.heading - _circuit.path.headings[200]), 0.05)


func test_grass_is_noticed_and_slows() -> void:
	var on_road: CarState = Fixtures.car_on("fiero_v8", _circuit, 200, 0.0, 30.0)
	var on_grass: CarState = Fixtures.car_on("fiero_v8", _circuit, 1500, 11.0, 30.0)
	_drive(on_road, DriverInput.new(), 60)
	_drive(on_grass, DriverInput.new(), 60)
	assert_eq(on_grass.surface, TrackSurface.Kind.GRASS)
	assert_lt(on_grass.speed, on_road.speed - 2.0)


func test_performance_of_every_handling() -> void:
	for mode: String in GameSettings.HANDLING_MODES:
		var car: CarState = Fixtures.car_on("fiero_v8", _circuit, 200, 0.0, 30.0)
		var work: Callable = func() -> void:
			_drive(car, DriverInput.new(0.3), 200, mode)
		assert_lt(Fixtures.time_ms(work), 90.0, "two hundred ticks of " + mode)


func _drive(
		car: CarState, input: DriverInput, ticks: int, mode: String = "arcade"
) -> void:
	var walls := WallContact.new(_circuit.surface, RaceEvents.new())
	var motion := CarMotion.new(_circuit.surface, walls, HandlingModel.load_model(mode))
	for _tick: int in ticks:
		motion.step(car, input, false, TICK)
