extends GutTest
## Checks pit lanes and stands along the lap.


func test_a_range_over_the_start_line() -> void:
	var pit := TracksideRange.new({ "side": -1, "start": -100, "end": 50 })
	for index: int in [900, 999, 0, 49]:
		assert_true(pit.covers(index, 1000), str(index))
	for index: int in [50, 500, 899]:
		assert_false(pit.covers(index, 1000), str(index))
	assert_eq(pit.first_index(1000), 900)
	assert_eq(pit.point_count(1000), 150)


func test_a_range_given_as_shares() -> void:
	var stand := TracksideRange.new(
			{ "side": 1, "slope": 0.5, "from_share": 0.25, "to_share": 0.5 }
	)
	assert_true(stand.covers(250, 1000))
	assert_false(stand.covers(500, 1000))
	assert_eq(stand.first_index(1000), 250)
	assert_eq(stand.point_count(1000), 250)
	assert_eq(stand.slope, 0.5)


func test_performance_of_covers() -> void:
	var pit := TracksideRange.new({ "side": -1, "start": -100, "end": 50 })
	var work: Callable = func() -> void:
		for index: int in 5000:
			pit.covers(index, 5000)
	assert_lt(Fixtures.time_ms(work), 20.0, "a whole lap")
