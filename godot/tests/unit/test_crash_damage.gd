extends GutTest
## Checks when and where a crash leaves a dent.


func test_a_gentle_touch_leaves_nothing() -> void:
	var car: CarState = Fixtures.car("miata")
	var level: CrashDamage.Level = CrashDamage.add_dent(car, Vector2(0.0, -2.0), 7.0)
	assert_eq(level, CrashDamage.Level.NONE)
	assert_eq(car.dents.size(), 0)


func test_dents_are_where_the_touch_was() -> void:
	var places: Dictionary[CarDent.Zone, Vector2] = {
		CarDent.Zone.NOSE: Vector2(0.3, -1.95),
		CarDent.Zone.TAIL: Vector2(0.3, 1.95),
		CarDent.Zone.LEFT: Vector2(-0.8, 0.4),
		CarDent.Zone.RIGHT: Vector2(0.8, 0.4),
	}
	for zone: CarDent.Zone in places:
		var car: CarState = Fixtures.car("miata")
		assert_eq(
				CrashDamage.add_dent(car, places[zone], 30.0), CrashDamage.Level.MAJOR
		)
		assert_eq(car.dents[0].zone, zone)
		assert_almost_eq(
				car.dents[0].at, 0.3 if car.dents[0].is_end() else -0.4, 0.0001
		)


func test_the_same_spot_only_gets_worse() -> void:
	var car: CarState = Fixtures.car("miata")
	CrashDamage.add_dent(car, Vector2(0.0, -2.0), 10.0)
	assert_false(car.dents[0].is_major)
	CrashDamage.add_dent(car, Vector2(0.1, -2.0), 40.0)
	assert_eq(car.dents.size(), 1)
	assert_true(car.dents[0].is_major)


func test_performance_of_dents() -> void:
	var car: CarState = Fixtures.car("miata")
	var work: Callable = func() -> void:
		for _number: int in 500:
			CrashDamage.add_dent(car, Vector2(0.0, -2.0), 30.0)
	assert_lt(Fixtures.time_ms(work), 20.0, "five hundred hits")
