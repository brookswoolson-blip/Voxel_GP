extends GutTest
## Checks the description of a dent.


func test_ends_and_sides() -> void:
	assert_true(CarDent.new(CarDent.Zone.NOSE, 0.0, true).is_end())
	assert_true(CarDent.new(CarDent.Zone.TAIL, 0.0, true).is_end())
	assert_false(CarDent.new(CarDent.Zone.LEFT, 0.0, true).is_end())


func test_height_is_on_the_body() -> void:
	for _number: int in 50:
		var dent := CarDent.new(CarDent.Zone.RIGHT, 0.4, false)
		assert_between(dent.height, 0.2, 0.9)
		assert_eq(dent.at, 0.4)


func test_performance_of_making_dents() -> void:
	var work: Callable = func() -> void:
		for _number: int in 1000:
			CarDent.new(CarDent.Zone.NOSE, 0.0, true)
	assert_lt(Fixtures.time_ms(work), 15.0, "a thousand dents")
