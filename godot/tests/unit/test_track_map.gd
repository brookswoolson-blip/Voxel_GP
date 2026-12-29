extends GutTest
## Checks the map of a circuit.

var _map: TrackMap
var _path: TrackPath = Fixtures.circuit("ra").path


func before_each() -> void:
	_map = add_child_autofree(TrackMap.new())
	_map.size = Vector2(200.0, 200.0)
	_map.show_path(_path)


func test_the_whole_circuit_fits() -> void:
	var box := Rect2(_map.to_map(_path.points[0]), Vector2.ZERO)
	for point: Vector2 in _path.points:
		box = box.expand(_map.to_map(point))
	assert_true(Rect2(0.0, 0.0, 200.0, 200.0).encloses(box))
	assert_almost_eq(maxf(box.size.x, box.size.y), 172.0, 2.0)
	assert_almost_eq(box.get_center(), Vector2(100.0, 100.0), Vector2.ONE * 2.0)


func test_north_is_up() -> void:
	var here: Vector2 = _map.to_map(Vector2.ZERO)
	assert_lt(_map.to_map(Vector2(0.0, -100.0)).y, here.y)
	assert_gt(_map.to_map(Vector2(100.0, 0.0)).x, here.x)


func test_drawing_with_cars() -> void:
	_map.show_cars([Fixtures.car("miata", true), Fixtures.car("miata")])
	await wait_process_frames(2)
	pass_test("drawn without errors")


func test_performance_of_showing_a_path() -> void:
	var work: Callable = func() -> void: _map.show_path(_path)
	assert_lt(Fixtures.time_ms(work), 15.0, "Road America")
