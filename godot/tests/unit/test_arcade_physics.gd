extends GutTest
## Checks Arcade handling against the original game's test runs.

const TICK = 1.0 / 120.0


func test_driving_matches_the_original() -> void:
	DriveCheck.compare(self, "arcade")


func test_brakes_do_not_reverse_without_waiting() -> void:
	var car: CarState = Fixtures.car("miata", true)
	car.speed = 10.0
	var physics := ArcadePhysics.new(HandlingModel.load_model("arcade"))
	var slowest: float = car.speed
	for _tick: int in 60:
		physics.step(car, DriverInput.new(0.0, 1.0, 0.0), 0.0, 0.0, TICK)
		assert_lte(car.speed, slowest)
		slowest = car.speed
	assert_gt(car.speed, 0.0)


func test_reversing_has_a_limit() -> void:
	var car: CarState = Fixtures.car("miata", true)
	var physics := ArcadePhysics.new(HandlingModel.load_model("arcade"))
	for _tick: int in 1200:
		physics.step(car, DriverInput.new(0.0, 1.0, 0.0), 0.0, 0.0, TICK)
	assert_almost_eq(car.speed, -ArcadePhysics.REVERSE_SPEED, 0.5)


func test_braking_hard_in_a_bend_never_spins_the_car() -> void:
	assert_eq(_spins_in_bends(HandlingModel.load_model("arcade")), 0)


func test_a_chance_of_spinning_can_be_set() -> void:
	var handling: HandlingModel = HandlingModel.load_model("arcade")
	handling.spin_chance = 0.8
	assert_gt(_spins_in_bends(handling), 10)


func test_performance_of_a_step() -> void:
	var car: CarState = Fixtures.car("miata", true)
	car.speed = 30.0
	var physics := ArcadePhysics.new(HandlingModel.load_model("arcade"))
	var input := DriverInput.new(1.0, 0.0, 0.3)
	var work: Callable = func() -> void:
		for _tick: int in 1000:
			physics.step(car, input, 0.0, 0.0, TICK)
	assert_lt(Fixtures.time_ms(work), 60.0, "a thousand steps")


## How many of fifty cars spin when they brake at full lock from racing speed.
func _spins_in_bends(handling: HandlingModel) -> int:
	var physics := ArcadePhysics.new(handling)
	var input := DriverInput.new(0.0, 1.0, 1.0, true)
	var spins: int = 0
	for _number: int in 50:
		var car: CarState = Fixtures.car("fiero_v8", true)
		car.speed = 50.0
		car.steer = 1.0
		for _tick: int in 180:
			physics.step(car, input, 0.0, 0.0, TICK)
			if car.spin_left > 0.0:
				spins += 1
				break
	return spins
