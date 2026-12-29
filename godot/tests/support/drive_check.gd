class_name DriveCheck
extends RefCounted
## Drives a car through the original game's twelve-second test run on level ground: full
## throttle, a gentle bend, then hard braking.

const TICK = 1.0 / 120.0
const TICKS = 1440
const TICKS_PER_ROW = 60
const CARS: Array[String] = ["fiero_v8", "miata", "niro", "3000gt", "nevera"]
## How far each figure may be from the original's.
const TOLERANCES: Array[float] = [0.01, 0.01, 0.001, 0.002, 0.5, 1.0, 0.001]


## The original's figures for one run, two rows a second.
static func expected_rows(car_title: String, mode: String) -> Array:
	for run: Dictionary in Fixtures.original("driving.json"):
		if run["car"] == car_title and run["mode"] == mode:
			return run["rows"]
	return []


## This game's figures: speed, side speed, yaw rate, heading, gear, rpm and fuel.
static func drive(car_id: String, mode: String) -> Array[Array]:
	var car: CarState = Fixtures.car(car_id, true)
	var handling: HandlingModel = HandlingModel.load_model(mode)
	car.dry_grip = car.lateral_grip / SpeedProfile.AVERAGE_GRIP
	car.set_wet_grip(1.0)
	var arcade := ArcadePhysics.new(handling)
	var tyres := TyrePhysics.new(handling)
	var rows: Array[Array] = []
	for tick: int in TICKS:
		var input: DriverInput = _input_at(tick * TICK)
		car.steer = move_toward(car.steer, input.steer, CarMotion.STICK_RATE * TICK)
		Drivetrain.update(car, input.throttle, TICK)
		if handling.is_tyre_model:
			tyres.step(car, input, false, 0.0, 0.0, TICK)
		else:
			arcade.step(car, input, 0.0, 0.0, TICK)
		if tick % TICKS_PER_ROW == TICKS_PER_ROW - 1:
			rows.append(
					[
						car.speed,
						car.side_speed,
						car.yaw_rate,
						car.heading,
						car.gear,
						car.rpm,
						car.fuel
					]
			)
	return rows


## The largest difference between two runs in one column.
static func worst_difference(rows: Array, expected: Array, column: int) -> float:
	var worst: float = 0.0
	for row: int in rows.size():
		worst = maxf(
				worst, absf(float(rows[row][column]) - float(expected[row][column]))
		)
	return worst


## Compare every recorded run of one way of handling with the original's.
static func compare(test: GutTest, mode: String) -> void:
	for car_id: String in CARS:
		var title: String = Fixtures.cars().find(car_id).title
		var expected: Array = expected_rows(title, mode)
		var rows: Array[Array] = drive(car_id, mode)
		test.assert_eq(rows.size(), expected.size(), title + " rows")
		for column: int in TOLERANCES.size():
			var worst: float = worst_difference(rows, expected, column)
			test.assert_lt(worst, TOLERANCES[column], "%s column %d" % [title, column])


## The driver's input at a time in the run.
static func _input_at(seconds: float) -> DriverInput:
	if seconds < 7.0:
		return DriverInput.new(1.0, 0.0, 0.0, true)
	if seconds < 9.0:
		return DriverInput.new(0.4, 0.0, 0.25 if seconds > 7.0 else 0.0, true)
	return DriverInput.new(0.0, 0.8, 0.0, true)
