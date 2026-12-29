extends GutTest
## Checks how an engine sounds from different places.


func test_revs_raise_the_pitch() -> void:
	var slow: EngineTone = _tone_at(2000.0)
	var fast: EngineTone = _tone_at(6000.0)
	assert_almost_eq(fast.pitch / slow.pitch, 3.0, 0.01)


func test_throttle_is_louder_and_brighter() -> void:
	var car: CarState = Fixtures.car("fiero_v8")
	car.rpm = 4000.0
	var coasting := EngineTone.new(car)
	car.throttle = 1.0
	var pulling := EngineTone.new(car)
	assert_gt(pulling.volume, coasting.volume)
	assert_gt(pulling.cutoff, coasting.cutoff)


func test_distance_and_side() -> void:
	var near: EngineTone = _from_afar(Vector2(10.0, 0.0), Vector2.ZERO)
	var far: EngineTone = _from_afar(Vector2(100.0, 0.0), Vector2.ZERO)
	assert_gt(near.volume, far.volume * 3.0)
	assert_gt(near.pan, 0.5, "on the right")
	assert_lt(_from_afar(Vector2(-10.0, 0.0), Vector2.ZERO).pan, -0.5)
	assert_eq(_from_afar(Vector2(300.0, 0.0), Vector2.ZERO).volume, 0.0)


func test_doppler() -> void:
	var still: EngineTone = _from_afar(Vector2(0.0, -50.0), Vector2.ZERO)
	var closing: EngineTone = _from_afar(Vector2(0.0, -50.0), Vector2(0.0, -40.0))
	assert_almost_eq(closing.pitch / still.pitch, 343.0 / 303.0, 0.01)


func test_every_car_has_a_sound() -> void:
	for spec: CarSpec in Fixtures.cars().cars:
		assert_true(EngineTone.sounds().has(spec.engine_sound), spec.id)
		assert_true(
				FileAccess.file_exists(
						"res://assets/audio/engines/%s.wav.import" % spec.engine_sound
				),
				spec.id
		)


func test_performance_of_a_field() -> void:
	var car: CarState = Fixtures.car("fiero_v8")
	var work: Callable = func() -> void:
		for _number: int in 600:
			EngineTone.from_afar(car, Transform3D.IDENTITY, Vector2.ZERO)
	assert_lt(Fixtures.time_ms(work), 40.0, "a hundred frames of six voices")


func _tone_at(rpm: float) -> EngineTone:
	var car: CarState = Fixtures.car("fiero_v8")
	car.rpm = rpm
	return EngineTone.new(car)


func _from_afar(place: Vector2, moving: Vector2) -> EngineTone:
	var car: CarState = Fixtures.car("fiero_v8")
	car.position = place
	return EngineTone.from_afar(car, Transform3D.IDENTITY, moving)
