extends GutTest
## Checks the fields round the Iowa tracks.


func test_corn_is_planted_away_from_the_track() -> void:
	var circuit: Circuit = Fixtures.circuit("i29")
	var map := GroundMap.new()
	var corn: BoxField = FarmPlanter.new(circuit, map, Color.GREEN).plant()
	assert_gt(corn.count(), 300)
	for batch: PackedFloat32Array in corn._batches.values():
		for row: int in range(0, batch.size(), BoxField.FLOATS_PER_BOX * 20):
			var place := Vector2(batch[row + 3], batch[row + 11])
			assert_gt(
					circuit.ground.distance_at(place), FarmPlanter.CLEAR_DISTANCE - 20.0
			)


func test_performance_of_planting() -> void:
	var circuit: Circuit = Fixtures.circuit("i29")
	var work: Callable = func() -> void:
		FarmPlanter.new(circuit, GroundMap.new(), Color.GREEN).plant()
	assert_lt(Fixtures.time_ms(work, 1), 3000.0, "the land round I-29 Speedway")
