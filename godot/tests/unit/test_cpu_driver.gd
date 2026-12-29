extends GutTest
## Checks that a CPU driver gets round a circuit and out of trouble.

const TICK = 1.0 / 120.0


func test_a_clean_lap_of_every_handling() -> void:
	for mode: String in ["arcade", "sim"]:
		var session: RaceSession = Fixtures.session("lime", mode)
		var driver := CpuDriver.new(
				session.circuit.surface, Fixtures.guide("lime", mode)
		)
		var car: CarState = session.player
		var off: int = 0
		var ticks: int = 0
		while session.timer.lap < 2 and ticks < 120 * 150:
			session.update(driver.drive(car, session.cars, TICK), TICK)
			ticks += 1
			var side: float = session.circuit.path.side_of(car.position, car.index)
			off += 1 if absf(side) > 9.0 else 0
		assert_eq(session.timer.lap, 2, mode + " finishes a lap")
		assert_lt(off * TICK, 3.0, mode + " seconds off the road")


func test_braking_for_a_slow_corner() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var guide: DriverGuide = Fixtures.guide("ra", "arcade")
	var slowest: int = 0
	for index: int in circuit.path.count:
		if guide.speeds[index] < guide.speeds[slowest]:
			slowest = index
	var car: CarState = Fixtures.car_on("fiero_v8", circuit, slowest - 30, 0.0, 75.0)
	var driver := CpuDriver.new(circuit.surface, guide)
	var input: DriverInput = driver.drive(car, [car], TICK)
	assert_gt(input.brake, 0.5)
	assert_eq(input.throttle, 0.0)


func test_performance_of_a_field() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var driver := CpuDriver.new(circuit.surface, Fixtures.guide("ra", "arcade"))
	var cars: Array[CarState] = []
	for number: int in 15:
		cars.append(Fixtures.car_on("miata", circuit, 300 + number * 9, 0.0, 40.0))
	var work: Callable = func() -> void:
		for _tick: int in 60:
			for car: CarState in cars:
				driver.drive(car, cars, TICK)
	assert_lt(Fixtures.time_ms(work) / 60.0, 3.0, "one tick of fifteen drivers")
