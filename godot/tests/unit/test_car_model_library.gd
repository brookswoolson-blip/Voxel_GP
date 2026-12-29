extends GutTest
## Checks that each model is built once and shared.


func test_models_are_shared() -> void:
	var library: CarModelLibrary = Fixtures.library()
	assert_eq(library.body_mesh("miata"), library.body_mesh("miata"))
	assert_gt(library.body("miata").quad_count(), 500)
	assert_gt(library.wheel_mesh("miata").get_faces().size(), 100)


func test_preparing_again_keeps_the_models() -> void:
	var library: CarModelLibrary = Fixtures.library()
	var before: ArrayMesh = library.body_mesh("miata")
	var miata: CarSpec = Fixtures.cars().find("miata")
	library.prepare([miata, miata])
	assert_eq(library.body_mesh("miata"), before)


func test_performance_of_a_field_of_eight() -> void:
	var specs: Array[CarSpec] = Fixtures.cars().cars.slice(0, 8)
	var work: Callable = func() -> void: CarModelLibrary.new().prepare(specs)
	assert_lt(Fixtures.time_ms(work, 1), 20000.0, "eight different cars")
