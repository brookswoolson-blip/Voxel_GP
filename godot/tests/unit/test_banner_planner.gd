extends GutTest
## Checks where banners hang.


func test_every_circuit_has_some_on_both_sides() -> void:
	for definition: TrackDefinition in Fixtures.tracks().tracks:
		var circuit: Circuit = Fixtures.circuit(definition.id)
		var on_side: Dictionary[float, int] = {}
		for place: AdvertPlace in _places(definition.id):
			var side: float = signf(_side_of(circuit, place, 0.0))
			on_side[side] = on_side.get(side, 0) + 1
		assert_eq(on_side.size(), 2, definition.id)


func test_street_banners_hang_over_the_wall_and_off_the_road() -> void:
	for track_id: String in ["dsm", "sp"]:
		var circuit: Circuit = Fixtures.circuit(track_id)
		for place: AdvertPlace in _places(track_id):
			var half: float = BannerPlanner.VOXELS_WIDE * place.voxel_size / 2.0
			var over: float = place.transform.origin.y - _road_under(circuit, place)
			assert_gt(over, BarrierBuilder.STREET_WALL, track_id)
			for end: float in [-half, 0.0, half]:
				var side: float = absf(_side_of(circuit, place, end))
				assert_gt(side, circuit.definition.half_width, track_id)


func test_they_face_the_track() -> void:
	for track_id: String in ["dsm", "ra", "iowa"]:
		var path: TrackPath = Fixtures.circuit(track_id).path
		for place: AdvertPlace in _places(track_id):
			var spot := Vector2(place.transform.origin.x, place.transform.origin.z)
			var road: Vector2 = path.points[path.nearest_anywhere(spot)]
			var front := Vector2(place.transform.basis.z.x, place.transform.basis.z.z)
			assert_gt(spot.direction_to(road).dot(front), 0.9, track_id)


func test_marker_boards_stay_in_sight() -> void:
	var circuit: Circuit = Fixtures.circuit("dsm")
	var boards: Array[Vector3i] = BrakeBoards.new(circuit.surface).places()
	assert_gt(boards.size(), 0)
	for place: AdvertPlace in _places("dsm"):
		var spot := Vector2(place.transform.origin.x, place.transform.origin.z)
		for board: Vector3i in boards:
			var stand: Vector2 = circuit.path.point_beside(board.x, board.y * 6.8)
			assert_gt(spot.distance_to(stand), 5.0)


func test_performance_of_finding_places() -> void:
	var dsm: Callable = func() -> void: _places("dsm")
	assert_lt(Fixtures.time_ms(dsm), 500.0, "Des Moines")
	var spa: Callable = func() -> void: _places("spa")
	assert_lt(Fixtures.time_ms(spa), 1500.0, "Spa")


func _places(track_id: String) -> Array[AdvertPlace]:
	var circuit: Circuit = Fixtures.circuit(track_id)
	var data: Dictionary = AdvertList.new(circuit.definition).data
	return BannerPlanner.new(circuit.surface, data["banners"]).places()


## How far to the side of the track a point along a banner is.
func _side_of(circuit: Circuit, place: AdvertPlace, along: float) -> float:
	var spot: Vector3 = place.transform * Vector3(along, 0.0, 0.0)
	var flat := Vector2(spot.x, spot.z)
	return circuit.path.side_of(flat, circuit.path.nearest_anywhere(flat))


## The height of the road beside a banner.
func _road_under(circuit: Circuit, place: AdvertPlace) -> float:
	var flat := Vector2(place.transform.origin.x, place.transform.origin.z)
	return circuit.path.heights[circuit.path.nearest_anywhere(flat)]
