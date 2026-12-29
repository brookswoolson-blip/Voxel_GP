extends GutTest
## Checks which engines can be heard.

var _player: CarState
var _cars: Array[CarState]


func before_each() -> void:
	_player = Fixtures.car("miata", true)
	_cars = [_player]
	for number: int in 9:
		var car: CarState = Fixtures.car("miata")
		car.position = Vector2(0.0, -20.0 * (number + 1))
		_cars.append(car)


func test_the_nearest_are_heard() -> void:
	var choir: EngineChoir = add_child_autofree(EngineChoir.new())
	assert_eq(choir.nearest_rivals(_cars, _player, Vector3.ZERO), _cars.slice(1, 6))
	_cars[1].is_parked = true
	assert_eq(choir.nearest_rivals(_cars, _player, Vector3.ZERO), _cars.slice(2, 7))


func test_a_car_keeps_its_voice() -> void:
	var choir: EngineChoir = add_child_autofree(EngineChoir.new())
	choir.play(_cars, _player, Transform3D.IDENTITY, 0.016)
	var before: Array[CarState] = choir.voiced_cars()
	assert_eq(before[0], _player)
	_cars[1].position = Vector2(0.0, -999.0)
	choir.play(_cars, _player, Transform3D.IDENTITY, 0.016)
	var after: Array[CarState] = choir.voiced_cars()
	assert_eq(after[1], _cars[6], "the free voice goes to the next car")
	assert_eq(after.slice(2), before.slice(2))


func test_performance_of_a_frame() -> void:
	var choir: EngineChoir = add_child_autofree(EngineChoir.new())
	var work: Callable = func() -> void:
		for _frame: int in 60:
			choir.play(_cars, _player, Transform3D.IDENTITY, 0.016)
	assert_lt(Fixtures.time_ms(work) / 60.0, 1.0, "one frame")
