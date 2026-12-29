extends GutTest
## Checks where trees grow.


func test_trees_keep_off_the_track() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var trees: BoxField = ForestPlanter.new(circuit, GroundMap.new()).plant()
	assert_gt(trees.count(), 500)
	for batch: PackedFloat32Array in trees._batches.values():
		for row: int in range(0, batch.size(), BoxField.FLOATS_PER_BOX * 20):
			var place := Vector2(batch[row + 3], batch[row + 11])
			assert_gt(
					circuit.ground.distance_at(place), ForestPlanter.CLEAR_DISTANCE - 25.0
			)


func test_woods_come_and_go() -> void:
	var least: float = INF
	var most: float = -INF
	for step: int in 200:
		var here: float = ForestPlanter.woodedness(step * 11.0, step * 5.0)
		least = minf(least, here)
		most = maxf(most, here)
	assert_gt(most - least, 0.5)


func test_performance_of_planting() -> void:
	var circuit: Circuit = Fixtures.circuit("ra")
	var map := GroundMap.new()
	var work: Callable = func() -> void: ForestPlanter.new(circuit, map).plant()
	assert_lt(Fixtures.time_ms(work, 1), 3000.0, "Road America")
