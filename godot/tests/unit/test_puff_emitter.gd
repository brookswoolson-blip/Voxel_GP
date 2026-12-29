extends GutTest
## Checks the settings of spray, smoke and sparks.


func test_settings() -> void:
	var emitter: PuffEmitter = autofree(PuffEmitter.new(20, 1.5, 0.4, Color.RED))
	assert_false(emitter.emitting)
	assert_eq(emitter.amount, 20)
	assert_eq(emitter.lifetime, 1.5)
	assert_eq(emitter.color_ramp.get_color(1).a, 0.0, "fades out")
	emitter.aim(Vector3.UP, 1.0, 2.0, 9.8).place(Vector3.ONE, Vector3(0.1, 0.0, 0.1))
	assert_eq(emitter.gravity, Vector3(0.0, -9.8, 0.0))
	assert_eq(emitter.position, Vector3.ONE)


func test_performance_of_making() -> void:
	var work: Callable = func() -> void:
		for _number: int in 60:
			PuffEmitter.new(20, 1.5, 0.4, Color.RED).free()
	assert_lt(Fixtures.time_ms(work), 60.0, "the emitters of fifteen cars")
