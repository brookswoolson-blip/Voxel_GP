extends GutTest
## Checks where billboards stand.

const HALF_WIDTH = 8.0


func test_every_circuit_but_the_streets_has_some() -> void:
	for track_id: String in ["ra", "spa", "iowa", "lime", "interlagos"]:
		assert_gt(_places(track_id).size(), 2, track_id)
	for street: String in ["dsm", "sp"]:
		assert_eq(_places(street).size(), 0, street)


func test_they_are_out_of_the_cars_reach_and_in_front_of_the_trees() -> void:
	for track_id: String in ["ra", "spa", "iowa"]:
		var circuit: Circuit = Fixtures.circuit(track_id)
		var fence: float = FenceLine.new(circuit.surface).distance()
		for place: AdvertPlace in _places(track_id):
			for end: float in [-HALF_WIDTH, 0.0, HALF_WIDTH]:
				var spot: Vector3 = place.transform * Vector3(end, 0.0, 0.0)
				var flat := Vector2(spot.x, spot.z)
				var nearest: int = circuit.path.nearest_anywhere(flat)
				var apart: float = flat.distance_to(circuit.path.points[nearest])
				assert_gt(apart, fence - 0.5, track_id)
				if track_id != "iowa":
					assert_lt(apart, ForestPlanter.CLEAR_DISTANCE + 1.0, track_id)


func test_drivers_see_their_fronts() -> void:
	var path: TrackPath = Fixtures.circuit("ra").path
	for place: AdvertPlace in _places("ra"):
		var spot := Vector2(place.transform.origin.x, place.transform.origin.z)
		var before: int = posmod(
				path.nearest_anywhere(spot) - int(80.0 / path.spacing), path.count
		)
		var driver: Vector3 = MathUtils.to_world(
				path.points[before], path.heights[before]
		)
		var towards: Vector3 = place.transform.origin.direction_to(driver)
		assert_gt(towards.dot(place.transform.basis.z), 0.4)


func test_none_is_behind_a_wall_or_a_grandstand() -> void:
	var circuit: Circuit = Fixtures.circuit("iowa")
	for place: AdvertPlace in _places("iowa"):
		var spot := Vector2(place.transform.origin.x, place.transform.origin.z)
		var index: int = circuit.path.nearest_anywhere(spot)
		var side: float = signf(circuit.path.side_of(spot, index))
		assert_eq(circuit.surface.wall_face(index, side), 0.0)
		assert_null(circuit.definition.stand_at(index, circuit.path.count, side))


func test_performance_of_the_longest_lap() -> void:
	var work: Callable = func() -> void: _places("spa")
	assert_lt(Fixtures.time_ms(work), 1500.0, "Spa")


func _places(track_id: String) -> Array[AdvertPlace]:
	var circuit: Circuit = Fixtures.circuit(track_id)
	var data: Dictionary = AdvertList.new(circuit.definition).data
	return BillboardPlanner.new(circuit.surface, data["billboards"]).places()
