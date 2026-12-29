extends GutTest
## Checks how cars fail and where they stop.


func test_the_player_never_breaks_down() -> void:
	var breakdown := Breakdown.new(Fixtures.circuit("ra").surface)
	var car: CarState = Fixtures.car("miata", true)
	for _try: int in 500:
		breakdown.plan(car, 5)
		assert_eq(car.breakdown_at, INF)


func test_about_one_in_fifty_fails() -> void:
	seed(4)
	var breakdown := Breakdown.new(Fixtures.circuit("ra").surface)
	var car: CarState = Fixtures.car("miata")
	var count: int = Fixtures.circuit("ra").path.count
	var failures: int = 0
	for _try: int in 5000:
		breakdown.plan(car, 5)
		if car.breakdown_at < INF:
			failures += 1
			assert_between(car.breakdown_at, 0.299 * count, 4.701 * count)
	assert_between(failures, 70, 130)


func test_a_broken_car_pulls_off_and_parks() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var breakdown := Breakdown.new(circuit.surface)
	var car: CarState = Fixtures.car_on("miata", circuit, 400, 2.0, 15.0)
	breakdown.start(car, "engine")
	assert_true(car.is_broken)
	assert_eq(car.broken_reason, "engine")
	assert_gt(absf(car.pull_off_side), circuit.path.definition.half_width)
	var input: DriverInput = breakdown.drive(car, 0.1)
	assert_ne(input.steer, 0.0)
	car.position = circuit.path.point_beside(400, car.pull_off_side)
	car.speed = 0.0
	breakdown.drive(car, 0.1)
	assert_true(car.is_parked)


func test_performance_of_driving() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var breakdown := Breakdown.new(circuit.surface)
	var car: CarState = Fixtures.car_on("miata", circuit, 400, 2.0, 15.0)
	breakdown.start(car, "engine")
	var work: Callable = func() -> void:
		for _number: int in 1000:
			breakdown.drive(car, 0.0001)
	assert_lt(Fixtures.time_ms(work), 60.0, "a thousand ticks")
