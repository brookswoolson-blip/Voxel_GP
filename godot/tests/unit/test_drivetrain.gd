extends GutTest
## Checks engines, gears, fuel and batteries.

const TICK = 1.0 / 120.0


func test_revs_follow_speed_and_gear() -> void:
	var car: CarState = Fixtures.car("fiero_v8")
	var spec: CarSpec = car.spec
	var wheel: float = 30.0 / (TAU * car.tyre_radius) * 60.0
	var expected: float = wheel * spec.ratios[1] * spec.final_drive
	assert_almost_eq(Drivetrain.rpm_at(car, 30.0, 1), expected, 0.5)


func test_torque_peaks_and_ends_at_the_redline() -> void:
	var car: CarState = Fixtures.car("fiero_v8")
	var spec: CarSpec = car.spec
	var peak: float = Drivetrain.engine_torque(car, spec.torque_peak_rpm)
	assert_almost_eq(peak, spec.peak_torque, spec.peak_torque * 0.05)
	assert_lt(Drivetrain.engine_torque(car, 1000.0), peak)
	assert_eq(Drivetrain.engine_torque(car, spec.redline), 0.0)


func test_gears_go_up_and_down() -> void:
	var car: CarState = Fixtures.car("fiero_v8")
	car.speed = 60.0
	Drivetrain.update(car, 1.0, TICK)
	assert_gt(car.gear, 1)
	assert_gt(car.shift_left, 0.0)
	assert_eq(Drivetrain.drive_force(car, 60.0, 1.0), 0.0, "no drive while shifting")
	car.speed = 3.0
	Drivetrain.update(car, 0.0, TICK)
	assert_eq(car.gear, 0)


func test_over_revving_hurts_the_engine() -> void:
	var car: CarState = Fixtures.car("miata")
	car.speed = 200.0
	for _tick: int in 120:
		Drivetrain.update(car, 1.0, TICK)
	assert_lt(car.engine_health, 1.0)
	assert_gte(car.engine_health, Drivetrain.BLOWN_HEALTH)


func test_driving_uses_fuel_or_charge() -> void:
	var petrol: CarState = Fixtures.car("miata")
	Drivetrain.burn(petrol, 4000.0, 40.0, 10.0)
	var work: float = 4000.0 * 40.0 / CarSpec.DRIVE_EFFICIENCY * 10.0
	var used: float = petrol.spec.fuel_capacity - petrol.fuel
	assert_almost_eq(used, work * Drivetrain.FUEL_PER_JOULE, 0.00001)
	var electric: CarState = Fixtures.car("nevera")
	Drivetrain.burn(electric, 4000.0, 40.0, 10.0)
	assert_between(electric.charge, 0.98, 0.9999)


func test_performance_of_updates() -> void:
	var car: CarState = Fixtures.car("fiero_v8")
	car.speed = 40.0
	var work: Callable = func() -> void:
		for _tick: int in 1000:
			Drivetrain.update(car, 1.0, TICK)
			Drivetrain.drive_force(car, 40.0, 1.0)
	assert_lt(Fixtures.time_ms(work), 60.0, "a thousand ticks")
