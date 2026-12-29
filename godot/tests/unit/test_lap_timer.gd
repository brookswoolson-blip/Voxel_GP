extends GutTest
## Checks counting and timing laps.

const COUNT = 1000
const TICK = 0.1
var _timer: LapTimer
var _car: CarState


func before_each() -> void:
	_timer = LapTimer.new(COUNT)
	_car = Fixtures.car("miata", true)
	_car.stand_at(Vector2.ZERO, 0.0, COUNT - 30)
	_car.speed = 50.0


func test_the_first_crossing_starts_the_clock() -> void:
	assert_eq(_go(20, 1), LapTimer.Crossing.NONE)
	assert_eq(_timer.lap_time, 0.0)
	assert_eq(_go(20, 1), LapTimer.Crossing.STARTED)
	assert_eq(_timer.lap, 1)
	assert_eq(_timer.last_lap, -1.0)


func test_a_whole_lap_is_timed() -> void:
	_go(20, 2)
	assert_eq(_go(20, 50), LapTimer.Crossing.LAP_DONE)
	assert_eq(_timer.lap, 2)
	assert_almost_eq(_timer.last_lap, 5.0, 0.11)


func test_turning_round_at_the_line_is_no_lap() -> void:
	_go(20, 3)
	_go(-20, 3)
	assert_eq(_go(20, 3), LapTimer.Crossing.NONE)
	assert_eq(_timer.lap, 1)


func test_wrong_way_shows_after_a_moment() -> void:
	_go(-20, 5)
	assert_false(_timer.is_wrong_way())
	_go(-20, 5)
	assert_true(_timer.is_wrong_way())
	_go(20, 10)
	assert_false(_timer.is_wrong_way())


func test_performance_of_updates() -> void:
	assert_lt(Fixtures.time_ms(_go.bind(1, 1000)), 25.0, "a thousand ticks")


func _go(step: int, ticks: int) -> LapTimer.Crossing:
	var crossing: LapTimer.Crossing = LapTimer.Crossing.NONE
	for _tick: int in ticks:
		_car.last_index = _car.index
		_car.index = posmod(_car.index + step, COUNT)
		_car.index_step = step
		var now: LapTimer.Crossing = _timer.update(_car, TICK)
		crossing = now if now != LapTimer.Crossing.NONE else crossing
	return crossing
