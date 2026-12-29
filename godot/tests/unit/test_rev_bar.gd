extends GutTest
## Checks how many blocks the engine speed lights.


func test_blocks() -> void:
	assert_eq(RevBar.blocks_for(0.0, 7000.0), 0)
	assert_eq(RevBar.blocks_for(3500.0, 7000.0), 5)
	assert_eq(RevBar.blocks_for(7000.0, 7000.0), RevBar.RED_FROM)
	assert_eq(RevBar.blocks_for(99000.0, 7000.0), RevBar.BLOCKS)


func test_it_has_room_for_all_blocks() -> void:
	var bar: RevBar = add_child_autofree(RevBar.new())
	bar.show_revs(4000.0, 7000.0)
	assert_eq(bar.custom_minimum_size.x, 130.0)
	await wait_process_frames(2)


func test_performance_of_updates() -> void:
	var bar: RevBar = add_child_autofree(RevBar.new())
	var work: Callable = func() -> void:
		for number: int in 1000:
			bar.show_revs(number * 7.0, 7000.0)
	assert_lt(Fixtures.time_ms(work), 15.0, "a thousand updates")
