extends GutTest
## Checks the figures read from a car's file.


func test_figures_are_converted() -> void:
	var data: Dictionary = JsonFile.read("res://data/cars/miata.json")
	var spec := CarSpec.new(data)
	assert_eq(spec.id, "miata")
	assert_almost_eq(spec.top_speed, float(data["physics"]["top_mph"]) * 0.44704, 0.001)
	assert_almost_eq(
			spec.wheel_power, float(data["physics"]["power_hp"]) * 745.7 * 0.85, 0.1
	)
	var tank: float = float(data["physics"]["tank_litres"]) * 0.745
	var ready: float = float(data["physics"]["curb_kg"]) + CarSpec.DRIVER_KG
	assert_almost_eq(spec.dry_mass + tank, ready, 0.001)


func test_every_car_makes_sense() -> void:
	for spec: CarSpec in Fixtures.cars().cars:
		assert_true(spec.car_class in ["S", "A", "B"], spec.id)
		assert_between(spec.dry_mass, 700.0, 2700.0, spec.id)
		assert_between(spec.top_speed, 40.0, 140.0, spec.id)
		assert_between(spec.front_weight, 0.3, 0.7, spec.id)
		assert_eq(spec.paint_names.size(), spec.paint_colours.size(), spec.id)
		assert_true(FileAccess.file_exists("res://assets/cars/%s.vox" % spec.model))


func test_performance_of_reading() -> void:
	var data: Dictionary = JsonFile.read("res://data/cars/miata.json")
	var work: Callable = func() -> void:
		for _number: int in 33:
			CarSpec.new(data)
	assert_lt(Fixtures.time_ms(work), 20.0, "thirty-three cars")
