extends GutTest
## Checks how a CPU driver sees the cars around.

var _path: TrackPath = Fixtures.circuit("ra").path
var _me: CarState


func before_each() -> void:
	_me = _car(200, 0.0, 40.0)


func test_an_empty_road() -> void:
	var view: TrafficView = _look([_me])
	assert_false(view.is_chasing)
	assert_eq(view.speed_limit, INF)
	assert_eq(view.keep_clear(3.0), 3.0)


func test_a_slow_car_ahead() -> void:
	var view: TrafficView = _look([_me, _car(218, 0.5, 20.0)])
	assert_true(view.is_chasing)
	assert_almost_eq(view.passing_side, 0.5 - TrafficView.PASSING_ROOM, 0.05)
	assert_lt(view.speed_limit, 40.0)


func test_a_car_alongside_needs_room() -> void:
	var view: TrafficView = _look([_me, _car(201, 2.4, 40.0)])
	assert_lt(view.free_to, 1.0)
	assert_lt(view.keep_clear(4.0), 1.0)
	assert_eq(view.speed_limit, INF)


func test_cars_far_away_do_not_matter() -> void:
	var view: TrafficView = _look([_me, _car(700, 0.0, 0.0), _car(100, 0.0, 60.0)])
	assert_false(view.is_chasing)
	assert_eq(view.speed_limit, INF)


func test_performance_with_a_full_field() -> void:
	var field: Array[CarState] = [_me]
	for number: int in 14:
		field.append(_car(170 + number * 5, 1.0, 40.0))
	var work: Callable = func() -> void:
		for _number: int in 100:
			_look(field)
	assert_lt(Fixtures.time_ms(work), 30.0, "a hundred looks at fifteen cars")


func _car(index: int, side: float, speed: float) -> CarState:
	return Fixtures.car_on("miata", Fixtures.circuit("ra"), index, side, speed)


func _look(cars: Array[CarState]) -> TrafficView:
	var view := TrafficView.new(_me, _path, CpuDriver.ROAD_EDGE, 12.0)
	view.look_at_cars(cars)
	return view
