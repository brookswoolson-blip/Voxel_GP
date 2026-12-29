extends GutTest
## Checks the ground of a real town.

var _path: TrackPath = Fixtures.circuit("dsm").path
var _town: Dictionary = SceneryPlan.new(_path).town


func test_what_lies_where() -> void:
	var map: GroundMap = _lay()
	# Metres east and north of the middle of the map's data.
	var known: Dictionary[Vector2, GroundMap.Kind] = {
		Vector2(640, 260): GroundMap.Kind.WATER,
		Vector2(200, 193): GroundMap.Kind.TARMAC,
		Vector2(435, 600): GroundMap.Kind.TARMAC,
	}
	for place: Vector2 in known:
		assert_eq(map.kind_at(_path.from_layout(place)), known[place], str(place))


func test_the_circuit_runs_on_streets_and_bridges() -> void:
	var map: GroundMap = _lay()
	var on_street: int = 0
	for index: int in _path.count:
		var kind: GroundMap.Kind = map.kind_at(_path.points[index])
		on_street += int(kind == GroundMap.Kind.TARMAC or _path.is_bridge(index))
	assert_gt(float(on_street) / _path.count, 0.99)


func test_performance_of_laying_a_town() -> void:
	var work: Callable = func() -> void: _lay()
	assert_lt(Fixtures.time_ms(work, 1), 1200.0)


func _lay() -> GroundMap:
	var map := GroundMap.new()
	TownGround.new(_path, map).lay(_town)
	return map
