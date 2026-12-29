extends GutTest
## Checks named stretches of a lap.


func test_title_case() -> void:
	assert_eq(TrackSection.title_case("turn 3 · the kink"), "Turn 3 · The Kink")
	assert_eq(TrackSection.title_case("Curva do Sol"), "Curva do Sol")
	assert_eq(TrackSection.title_case("top Of The hill"), "Top of the Hill")


func test_contains_both_ends() -> void:
	var section := TrackSection.new(10, 20, "Turn 1")
	assert_true(section.contains(10))
	assert_true(section.contains(20))
	assert_false(section.contains(9))
	assert_false(section.contains(21))


func test_performance_of_titles() -> void:
	var work: Callable = func() -> void:
		for _number: int in 200:
			TrackSection.title_case("top Of The hill · turn 9")
	assert_lt(Fixtures.time_ms(work), 20.0, "two hundred titles")
