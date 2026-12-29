extends GutTest
## Checks Simcade and Simulation handling against the original game's test runs.

const TICK = 1.0 / 120.0


func test_simcade_matches_the_original() -> void:
	DriveCheck.compare(self, "simcade")


func test_simulation_matches_the_original() -> void:
	DriveCheck.compare(self, "sim")


func test_a_car_at_rest_stays_at_rest() -> void:
	var car: CarState = Fixtures.car("miata", true)
	car.set_wet_grip(1.0)
	var physics := TyrePhysics.new(HandlingModel.load_model("sim"))
	for _tick: int in 240:
		physics.step(car, DriverInput.held(), false, 0.0, 0.0, TICK)
	assert_almost_eq(car.speed, 0.0, 0.01)
	assert_almost_eq(car.heading, 0.0, 0.001)


func test_a_wet_road_stops_later() -> void:
	assert_gt(_speed_after_braking(0.67), _speed_after_braking(1.0) + 1.0)


func test_performance_of_a_step() -> void:
	var car: CarState = Fixtures.car("miata", true)
	car.speed = 30.0
	var physics := TyrePhysics.new(HandlingModel.load_model("sim"))
	var input := DriverInput.new(1.0, 0.0, 0.3, true)
	var work: Callable = func() -> void:
		for _tick: int in 1000:
			physics.step(car, input, false, 0.0, 0.0, TICK)
	assert_lt(Fixtures.time_ms(work), 250.0, "a thousand steps")


func _speed_after_braking(grip: float) -> float:
	var car: CarState = Fixtures.car("miata", true)
	car.set_wet_grip(grip)
	car.speed = 40.0
	var physics := TyrePhysics.new(HandlingModel.load_model("simcade"))
	for _tick: int in 240:
		physics.step(car, DriverInput.new(0.0, 1.0, 0.0, true), false, 0.0, 0.0, TICK)
	return car.speed
