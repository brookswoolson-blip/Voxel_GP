extends GutTest
## Checks how cars pull each other along.

var _circuit: Circuit = Fixtures.circuit("ra")


func test_following_closely_gives_a_tow() -> void:
	var front: CarState = _car(210, 0.0)
	var back: CarState = _car(200, 0.0)
	_run([front, back])
	assert_gt(back.tow, 0.3)
	assert_gt(front.pushed, 0.05)
	assert_eq(front.tow, 0.0)
	assert_gt(Slipstream.pull(back), 0.5)
	assert_lt(Slipstream.grip(back), 1.0)


func test_far_or_to_the_side_gives_none() -> void:
	var front: CarState = _car(300, 0.0)
	var side: CarState = _car(210, 5.0)
	var back: CarState = _car(200, 0.0)
	_run([front, side, back])
	assert_lt(back.tow, 0.02)


func test_side_by_side_pulls_one_and_holds_the_other() -> void:
	var left: CarState = _car(200, 0.0)
	var right: CarState = _car(202, 2.1)
	_run([left, right])
	assert_gt(left.side_pull, 0.1)
	assert_gt(Slipstream.drag(right), 0.1)


func test_broken_cars_leave_no_wake() -> void:
	var front: CarState = _car(210, 0.0)
	front.is_broken = true
	var back: CarState = _car(200, 0.0)
	_run([front, back])
	assert_eq(back.tow, 0.0)


func test_performance_with_a_full_field() -> void:
	var cars: Array[CarState] = []
	for number: int in 15:
		cars.append(_car(200 + number * 6, 0.0))
	var work: Callable = func() -> void:
		for _tick: int in 60:
			Slipstream.update(cars, _circuit.path, 1.0 / 120.0)
	assert_lt(Fixtures.time_ms(work) / 60.0, 1.5, "one tick of fifteen cars")


func _car(index: int, side: float) -> CarState:
	return Fixtures.car_on("miata", _circuit, index, side, 55.0)


func _run(cars: Array[CarState]) -> void:
	for _tick: int in 240:
		Slipstream.update(cars, _circuit.path, 1.0 / 120.0)
