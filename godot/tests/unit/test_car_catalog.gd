extends GutTest
## Checks the list of cars and choosing opponents.


func test_all_cars_by_name() -> void:
	var catalog: CarCatalog = Fixtures.cars()
	assert_eq(catalog.cars.size(), 33)
	assert_eq(catalog.find("miata").title, "Miata")
	assert_not_null(catalog.find("no such car"))
	for number: int in range(1, 33):
		var before: String = catalog.cars[number - 1].title
		assert_lte(before.naturalnocasecmp_to(catalog.cars[number].title), 0)


func test_opponents_are_from_the_same_class_first() -> void:
	var catalog: CarCatalog = Fixtures.cars()
	var mine: CarSpec = catalog.find("fiero_v8")
	for entry: CarEntry in catalog.pick_opponents(mine, 0, 14, false):
		assert_eq(entry.spec.car_class, mine.car_class)
		assert_false(
				entry.spec == mine and entry.paint == 0, "never the player's own car"
		)


func test_open_class_mixes_and_nobody_is_there_twice() -> void:
	var catalog: CarCatalog = Fixtures.cars()
	var names: Dictionary[String, bool] = {}
	var classes: Dictionary[String, bool] = {}
	for _try: int in 5:
		names.clear()
		for entry: CarEntry in catalog.pick_opponents(catalog.cars[0], 0, 14, true):
			names[entry.full_name()] = true
			classes[entry.spec.car_class] = true
		assert_eq(names.size(), 14)
	assert_eq(classes.size(), 3)


func test_performance_of_choosing() -> void:
	var catalog: CarCatalog = Fixtures.cars()
	var work: Callable = func() -> void:
		catalog.pick_opponents(catalog.cars[0], 0, 14, false)
	assert_lt(Fixtures.time_ms(work), 10.0, "one field")
