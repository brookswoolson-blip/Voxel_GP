extends GutTest
## Checks that the drawn car follows the driven one.

var _car: CarState
var _view: CarView


func before_each() -> void:
	_car = Fixtures.car("miata", true)
	_view = CarView.new(_car, Fixtures.library())
	add_child_autofree(_view)


func test_place_and_direction() -> void:
	_car.stand_at(Vector2(10.0, -20.0), 0.7, 0)
	_car.height = 3.0
	_view.follow()
	assert_eq(_view.position, Vector3(10.0, 3.0, -20.0))
	var ahead: Vector3 = -_view.basis.z
	assert_almost_eq(Vector2(ahead.x, ahead.z), _car.forward(), Vector2.ONE * 0.0001)


func test_dents_change_the_body() -> void:
	var body: MeshInstance3D = _view.get_child(0)
	var whole: Mesh = body.mesh
	_car.dents.append(CarDent.new(CarDent.Zone.NOSE, 0.0, true))
	_view.update_dents()
	await wait_until(func() -> bool: return body.mesh != whole, 5.0)
	assert_ne(body.mesh, whole)
	_car.dents.clear()
	_view.update_dents()
	assert_eq(body.mesh, whole)


func test_the_body_can_be_hidden() -> void:
	_view.set_body_visible(false)
	assert_false((_view.get_child(0) as Node3D).visible)


func test_performance_of_following() -> void:
	var work: Callable = func() -> void:
		for _number: int in 150:
			_view.follow()
	assert_lt(Fixtures.time_ms(work), 20.0, "ten frames of fifteen cars")
