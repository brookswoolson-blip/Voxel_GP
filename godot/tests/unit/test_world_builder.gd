extends GutTest
## Checks that whole circuits can be built, also in the background.


func test_road_course_street_and_farm() -> void:
	for track_id: String in ["lime", "sp", "i29"]:
		var world: Node3D = autofree(_builder(track_id).build())
		assert_gt(world.get_child_count(), 5, track_id)


func test_it_says_what_it_is_doing() -> void:
	var builder: WorldBuilder = _builder("lime")
	assert_eq(builder.stage, "")
	(autofree(builder.build()) as Node3D).name = "World"
	assert_ne(builder.stage, "")


func test_building_on_another_thread() -> void:
	var thread := Thread.new()
	var builder: WorldBuilder = _builder("iowa")
	thread.start(builder.build)
	var world: Node3D = autofree(thread.wait_to_finish())
	assert_gt(world.get_child_count(), 5)


func test_performance_of_a_whole_circuit() -> void:
	var builder: WorldBuilder = _builder("lime")
	var work: Callable = func() -> void: builder.build().free()
	assert_lt(Fixtures.time_ms(work, 1), 10000.0, "Lime Rock")


func _builder(track_id: String) -> WorldBuilder:
	return WorldBuilder.new(
			Fixtures.circuit(track_id), Fixtures.guide(track_id, "arcade").line
	)
