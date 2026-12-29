extends GutTest
## Checks a car in one of its paints.


func test_name_and_colour() -> void:
	var spec: CarSpec = Fixtures.cars().find("miata")
	var entry := CarEntry.new(spec, 1)
	assert_eq(entry.full_name(), "Miata · " + spec.paint_names[1])
	assert_eq(entry.colour(), spec.paint_colours[1])


func test_performance_of_names() -> void:
	var entry := CarEntry.new(Fixtures.cars().find("miata"), 0)
	var work: Callable = func() -> void:
		for _number: int in 1000:
			entry.full_name()
	assert_lt(Fixtures.time_ms(work), 15.0, "a thousand names")
