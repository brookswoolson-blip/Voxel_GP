extends GutTest
## Checks that dents bend the body where they are and nowhere else.

var _spec: CarSpec = Fixtures.cars().find("miata")


func test_a_dent_pushes_inwards() -> void:
	var nose := Vector3(0.0, 0.5, -_spec.length / 2.0)
	var push: Vector4 = _shaper(CarDent.Zone.NOSE, 0.0).push_at(nose)
	assert_gt(push.z, 0.08)
	var left := Vector3(-_spec.half_width, 0.5, 0.0)
	assert_gt(_shaper(CarDent.Zone.LEFT, 0.0).push_at(left).x, 0.04)


func test_the_rest_stays_as_it_was() -> void:
	var shaper: DentShaper = _shaper(CarDent.Zone.NOSE, 0.0)
	assert_eq(shaper.push_at(Vector3(0.0, 0.5, _spec.length / 2.0)), Vector4.ZERO)
	assert_eq(shaper.push_at(Vector3(0.0, 0.5, 0.0)), Vector4.ZERO)


func test_the_whole_body_is_left_alone() -> void:
	var library: CarModelLibrary = Fixtures.library()
	var whole: CarMeshData = library.body("miata")
	var before: PackedVector3Array = whole.vertices.duplicate()
	var bent: CarMeshData = _shaper(CarDent.Zone.NOSE, 0.0).shape(whole)
	assert_eq(whole.vertices, before)
	assert_ne(bent.vertices, before)
	assert_ne(bent.colours, whole.colours, "scuffs show")
	assert_eq(bent.quad_count(), whole.quad_count())


func test_performance_of_shaping() -> void:
	var whole: CarMeshData = Fixtures.library().body("miata")
	var shaper: DentShaper = _shaper(CarDent.Zone.NOSE, 0.0)
	var work: Callable = func() -> void: shaper.shape(whole)
	assert_lt(Fixtures.time_ms(work), 400.0, "one body, in the background")


func _shaper(zone: CarDent.Zone, at: float) -> DentShaper:
	var dent := CarDent.new(zone, at, true)
	dent.height = 0.5
	return DentShaper.new(_spec, [dent])
