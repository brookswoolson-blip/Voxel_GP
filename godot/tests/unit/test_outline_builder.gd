extends GutTest
## Checks the plain buildings of a real town.

const WALLS: Array = [[150, 86, 64]]

var _circuit: Circuit = Fixtures.circuit("dsm")
var _town: Dictionary = SceneryPlan.new(_circuit.path).town


func test_a_building_covers_its_outline() -> void:
	var outline: Array = [[0, 0], [30, 0], [30, 20], [0, 20]]
	var node: MeshInstance3D = _build([{ "height": 15.0, "outline": outline }])
	var box: AABB = node.mesh.get_aabb()
	var corner: Vector2 = _circuit.path.from_layout(Vector2(0, 20))
	assert_almost_eq(Vector2(box.position.x, box.position.z), corner, Vector2.ONE * 0.1)
	assert_almost_eq(
			Vector2(box.size.x, box.size.z), Vector2(30, 20), Vector2.ONE * 0.1
	)
	assert_between(box.size.y, 15.0, 18.0)


func test_no_wall_stands_on_the_circuit() -> void:
	var path: TrackPath = _circuit.path
	var nearest: float = INF
	for building: Dictionary in _town["buildings"]:
		var outline := PackedVector2Array()
		for place: Array in building["outline"]:
			outline.append(path.from_layout(Vector2(place[0], place[1])))
		for index: int in range(0, path.count, 5):
			var point: Vector2 = path.points[index]
			if point.distance_squared_to(outline[0]) > 62500.0:
				continue
			if Geometry2D.is_point_in_polygon(point, outline):
				nearest = 0.0
			nearest = minf(nearest, _distance(point, outline))
	assert_gt(nearest, path.definition.half_width + TrackSurface.WALL_THICKNESS)


func test_performance_of_the_whole_town() -> void:
	var buildings: Array = _town["buildings"]
	assert_gt(buildings.size(), 200)
	var work: Callable = func() -> void:
		OutlineBuilder.new(_circuit, WALLS).build(buildings, null).free()
	assert_lt(Fixtures.time_ms(work), 250.0)


func _build(buildings: Array) -> MeshInstance3D:
	return autofree(OutlineBuilder.new(_circuit, WALLS).build(buildings, null))


## How far a point is from the nearest wall.
func _distance(point: Vector2, outline: PackedVector2Array) -> float:
	var least: float = INF
	for index: int in outline.size():
		var spot: Vector2 = Geometry2D.get_closest_point_to_segment(
				point, outline[index - 1], outline[index]
		)
		least = minf(least, spot.distance_to(point))
	return least
