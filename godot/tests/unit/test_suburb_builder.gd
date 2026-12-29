extends GutTest
## Checks houses, garden trees and beach stands.


func test_houses_stand_off_the_track() -> void:
	for track_id: String in ["dsm", "sp"]:
		var circuit: Circuit = Fixtures.circuit(track_id)
		var suburb: BoxField = _builder(circuit).build()
		assert_gt(suburb.count(), 20, track_id)
		for batch: PackedFloat32Array in suburb._batches.values():
			for row: int in range(0, batch.size(), BoxField.FLOATS_PER_BOX * 5):
				var place := Vector2(batch[row + 3], batch[row + 11])
				assert_gt(circuit.ground.distance_at(place), 5.0, track_id)


func test_performance_of_building() -> void:
	var builder: SuburbBuilder = _builder(Fixtures.circuit("sp"))
	var work: Callable = func() -> void: builder.build()
	assert_lt(Fixtures.time_ms(work, 1), 1500.0, "St. Petersburg")


func _builder(circuit: Circuit) -> SuburbBuilder:
	var plan := SceneryPlan.new(circuit.path)
	var map := GroundMap.new()
	plan.lay_ground(map, HeightField.new(circuit.surface))
	return SuburbBuilder.new(circuit, plan, map, WorldMaterials.new(circuit.theme))
