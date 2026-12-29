extends GutTest
## Checks the facts of a circuit.


func test_road_america() -> void:
	var track: TrackDefinition = Fixtures.tracks().find("ra")
	assert_eq(track.title, "Road America")
	assert_eq(track.kind(), "Road course")
	assert_eq(track.full_place(), "Elkhart Lake, Wisconsin, USA")


func test_kinds() -> void:
	assert_eq(Fixtures.tracks().find("iowa").kind(), "Oval")
	assert_eq(Fixtures.tracks().find("dsm").kind(), "Street circuit")


func test_pit_and_stands() -> void:
	var iowa: TrackDefinition = Fixtures.tracks().find("iowa")
	assert_eq(iowa.pit_side(0, 1400), -1)
	assert_eq(iowa.pit_side(700, 1400), 0)
	assert_not_null(iowa.stand_at(0, 1400, 1.0))
	assert_null(iowa.stand_at(0, 1400, -1.0))
	assert_eq(iowa.stand_at(600, 1400, 1.0).slope, 0.45)


func test_every_rain_chance_is_a_chance() -> void:
	for track: TrackDefinition in Fixtures.tracks().tracks:
		assert_between(track.rain_chance, 0.01, 0.99, track.id)


func test_performance_of_lookups() -> void:
	var iowa: TrackDefinition = Fixtures.tracks().find("iowa")
	var work: Callable = func() -> void:
		for index: int in 1400:
			iowa.stand_at(index, 1400, 1.0)
	assert_lt(Fixtures.time_ms(work), 15.0, "a whole lap")
