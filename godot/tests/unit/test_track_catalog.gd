extends GutTest
## Checks the list of circuits.


func test_all_sixteen_in_menu_order() -> void:
	var catalog := TrackCatalog.new()
	assert_eq(catalog.tracks.size(), 16)
	for number: int in range(1, 16):
		var before: TrackDefinition = catalog.tracks[number - 1]
		var after: TrackDefinition = catalog.tracks[number]
		var order: int = (
				TrackCatalog.REGIONS.find(before.region)
				- TrackCatalog.REGIONS.find(after.region)
		)
		assert_true(
				order < 0 or (order == 0 and before.title < after.title), after.title
		)


func test_find_and_neighbours() -> void:
	var catalog: TrackCatalog = Fixtures.tracks()
	assert_eq(catalog.find("spa").id, "spa")
	assert_not_null(catalog.find("no such track"))
	var first: TrackDefinition = catalog.tracks[0]
	assert_eq(catalog.neighbour(first, -1), catalog.tracks[-1])
	assert_eq(catalog.neighbour(catalog.tracks[-1], 1), first)


func test_performance_of_reading() -> void:
	var work: Callable = func() -> void: TrackCatalog.new()
	assert_lt(Fixtures.time_ms(work), 150.0, "every track file")
