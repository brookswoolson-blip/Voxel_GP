extends GutTest
## Checks cars touching each other.

const TICK = 1.0 / 120.0
var _circuit: Circuit = Fixtures.circuit("ra")
var _events: RaceEvents
var _collisions: CarCollisions


func before_each() -> void:
	_events = RaceEvents.new()
	_collisions = CarCollisions.new(WallContact.new(_circuit.surface, _events), _events)


func test_cars_apart_do_not_touch() -> void:
	var cars: Array[CarState] = [_car(200, 0.0, 30.0), _car(210, 0.0, 10.0)]
	_collisions.update(cars, TICK)
	assert_eq(cars[0].speed, 30.0)
	assert_eq(cars[1].speed, 10.0)


func test_running_into_the_back_shares_the_speed() -> void:
	watch_signals(_events)
	var cars: Array[CarState] = [_car(200, 0.0, 30.0), _car(203, 0.0, 10.0)]
	_collisions.update(cars, TICK)
	assert_almost_eq(cars[0].speed + cars[1].speed, 40.0, 0.5)
	assert_lt(cars[0].speed, cars[1].speed)
	assert_eq(cars[0].dents[0].zone, CarDent.Zone.NOSE)
	assert_eq(cars[1].dents[0].zone, CarDent.Zone.TAIL)
	assert_signal_emitted(_events, "car_dented")
	assert_signal_emitted(_events, "sound_made")


func test_overlapping_cars_are_pushed_apart() -> void:
	var cars: Array[CarState] = [_car(200, 0.0, 30.0), _car(200, 1.0, 30.0)]
	for _tick: int in 30:
		_collisions.update(cars, TICK)
	var gap: float = cars[0].position.distance_to(cars[1].position)
	assert_gte(gap, cars[0].spec.contact_radius * 2.0 - 0.01)


func test_performance_of_a_pack() -> void:
	var cars: Array[CarState] = []
	for number: int in 15:
		cars.append(_car(200 + number * 2, -4.0 + number % 3 * 4.0, 30.0))
	var work: Callable = func() -> void:
		for _tick: int in 30:
			_collisions.update(cars, TICK)
	assert_lt(Fixtures.time_ms(work) / 30.0, 3.0, "one tick of a tight pack")


func _car(index: int, side: float, speed: float) -> CarState:
	return Fixtures.car_on("miata", _circuit, index, side, speed)
