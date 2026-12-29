extends GutTest
## Checks the sounds of hits.


func test_loudness_fades_with_distance() -> void:
	assert_eq(CrashSounds.loudness_at(0.8, 0.0), 0.8)
	assert_almost_eq(CrashSounds.loudness_at(0.8, CrashSounds.REACH / 2.0), 0.4, 0.0001)
	assert_eq(CrashSounds.loudness_at(0.8, 200.0), 0.0)


func test_takes_exist_and_never_repeat_at_once() -> void:
	var sounds: CrashSounds = add_child_autofree(CrashSounds.new())
	for kind: StringName in CrashSounds.TAKES:
		var last: int = 0
		for _number: int in 30:
			var take: int = sounds.pick_take(kind)
			assert_ne(take, last, kind)
			assert_true(
					ResourceLoader.exists("%s/%s_%d.wav" % [CrashSounds.FOLDER, kind, take])
			)
			last = take


func test_only_what_can_be_heard_is_played() -> void:
	var sounds: CrashSounds = add_child_autofree(CrashSounds.new())
	var player: AudioStreamPlayer3D = sounds.get_child(0)
	sounds.play(&"car_tap", Vector3(100.0, 0.0, 0.0), 1.0, Vector3.ZERO)
	assert_null(player.stream)
	sounds.play(&"car_tap", Vector3(5.0, 0.0, 0.0), 1.0, Vector3.ZERO)
	assert_not_null(player.stream)
	assert_eq(player.position, Vector3(5.0, 0.0, 0.0))


func test_performance_of_playing() -> void:
	var sounds: CrashSounds = add_child_autofree(CrashSounds.new())
	var work: Callable = func() -> void:
		for _number: int in 50:
			sounds.play(&"car_tap", Vector3.ZERO, 1.0, Vector3.ZERO)
	assert_lt(Fixtures.time_ms(work), 60.0, "fifty hits")
