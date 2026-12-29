extends GutTest
## Checks both views.

var _circuit: Circuit = Fixtures.circuit("ra")
var _car: CarState
var _camera: RaceCamera


func before_each() -> void:
	_car = Fixtures.car_on("miata", _circuit, 300, 0.0, 30.0)
	_car.height = _circuit.path.heights[300]
	_camera = add_child_autofree(RaceCamera.new(_circuit.surface))


func test_chase_view_is_behind_and_above() -> void:
	_camera.follow(_car, 0.01)
	var place := Vector2(_camera.position.x, _camera.position.z)
	var behind: Vector2 = _car.position - _car.forward() * RaceCamera.CHASE_DISTANCE
	assert_almost_eq(place, behind, Vector2.ONE * 0.01)
	assert_almost_eq(_camera.position.y, _car.height + RaceCamera.CHASE_HEIGHT, 0.5)
	assert_gt((-_camera.basis.z).dot(MathUtils.to_world(_car.forward(), 0.0)), 0.95)


func test_chase_view_swings_round_slowly() -> void:
	_camera.follow(_car, 0.01)
	var before: float = _camera.rotation.y
	_car.heading += 0.5
	_camera.follow(_car, 0.01)
	assert_between(absf(_camera.rotation.y - before), 0.01, 0.2)
	_camera.jump()
	_camera.follow(_car, 0.01)
	assert_almost_eq(absf(_camera.rotation.y - before), 0.5, 0.001)


func test_the_right_stick_looks_round_the_car() -> void:
	_camera.look_stick = Vector2(90.0 / 179.0, 0.0)
	for _tick: int in 200:
		_camera.follow(_car, 0.01)
	var place := Vector2(_camera.position.x, _camera.position.z)
	var away: Vector2 = place - _car.position
	assert_almost_eq(
			away, _car.right() * -RaceCamera.CHASE_DISTANCE, Vector2.ONE * 0.05
	)
	assert_gt((-_camera.basis.z).dot(MathUtils.to_world(_car.right(), 0.0)), 0.95)
	_camera.look_stick = Vector2.ZERO
	for _tick: int in 200:
		_camera.follow(_car, 0.01)
	assert_almost_eq(
			_camera.rotation.y, wrapf(-_car.heading, -PI, PI), 0.01, "behind again"
	)


func test_looking_round_stays_inside_the_walls() -> void:
	var streets: Circuit = Fixtures.circuit("dsm")
	var camera: RaceCamera = add_child_autofree(RaceCamera.new(streets.surface))
	var half: float = streets.path.definition.half_width
	for index: int in [300, 700, 1100]:
		for side: float in [-1.0, 1.0]:
			var car: CarState = Fixtures.car_on(
					"miata", streets, index, side * (half - 1.2), 0.0
			)
			camera.jump()
			camera.look_stick = Vector2(-side * 0.5, 0.0)
			for _tick: int in 200:
				camera.follow(car, 0.01)
			var place := Vector2(camera.position.x, camera.position.z)
			var beside: int = streets.surface.index_beside(place, index)
			assert_lt(
					absf(streets.path.side_of(place, beside)), half, "%d %d" % [index, side]
			)


func test_the_cockpit_view_stays_ahead() -> void:
	_camera.is_cockpit = true
	_camera.look_stick = Vector2.RIGHT
	for _tick: int in 50:
		_camera.follow(_car, 0.01)
	assert_almost_eq(_camera.rotation.y, wrapf(-_car.heading, -PI, PI), 0.001)


func test_cockpit_view_is_in_the_seat() -> void:
	_camera.is_cockpit = true
	_camera.follow(_car, 0.01)
	var place := Vector2(_camera.position.x, _camera.position.z)
	var away: Vector2 = place - _car.position
	assert_lt(away.length(), 1.2)
	assert_lt(away.dot(_car.right()), 0.0, "on the left")
	assert_between(_camera.position.y - _car.height, 0.7, 1.7)


func test_speed_widens_the_view() -> void:
	_camera.follow(_car, 0.01)
	var slow: float = _camera.fov
	_car.speed = 90.0
	_camera.follow(_car, 0.01)
	assert_gt(_camera.fov, slow + 3.0)


func test_performance_of_following() -> void:
	var work: Callable = func() -> void:
		for _number: int in 200:
			_camera.follow(_car, 0.01)
	assert_lt(Fixtures.time_ms(work), 40.0, "two hundred frames")
