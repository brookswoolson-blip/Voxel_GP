extends GutTest
## Checks the blocks of flats round Interlagos.


func test_buildings_keep_their_distance() -> void:
	var circuit: Circuit = Fixtures.circuit("interlagos")
	var town: BoxField = _town(circuit).build()
	assert_gt(town.count(), 50)
	for batch: PackedFloat32Array in town._batches.values():
		for row: int in range(0, batch.size(), BoxField.FLOATS_PER_BOX):
			var place := Vector2(batch[row + 3], batch[row + 11])
			assert_gt(
					circuit.ground.distance_at(place), TownBuilder.CLEAR_DISTANCE - 30.0
			)


func test_performance_of_building() -> void:
	var town: TownBuilder = _town(Fixtures.circuit("interlagos"))
	var work: Callable = func() -> void: town.build()
	assert_lt(Fixtures.time_ms(work, 1), 1000.0, "the whole town")


func _town(circuit: Circuit) -> TownBuilder:
	var walls: Array = [[200, 190, 180], [170, 160, 150]]
	return TownBuilder.new(circuit, GroundMap.new(), walls)
