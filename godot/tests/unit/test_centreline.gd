extends GutTest
## Checks adding named sections to an unfinished centreline.


func test_sections_are_kept_in_order() -> void:
	var line := Centreline.new()
	line.add_section(0, 9, "Start")
	line.add_section(10, 19, "the hairpin")
	assert_eq(line.sections.size(), 2)
	assert_eq(line.sections[1].title, "The Hairpin")
	assert_eq(line.sections[1].first, 10)


func test_a_section_can_be_one_point() -> void:
	var line := Centreline.new()
	line.add_section(5, 5, "Bump")
	assert_true(line.sections[0].contains(5))


func test_performance_of_adding_sections() -> void:
	var work: Callable = func() -> void:
		var line := Centreline.new()
		for number: int in 200:
			line.add_section(number, number, "turn of the park")
	assert_lt(Fixtures.time_ms(work), 20.0, "two hundred sections")
