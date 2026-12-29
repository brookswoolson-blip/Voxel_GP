extends GutTest
## Checks buses and endless sounds.


func test_a_bus_is_made_once() -> void:
	var index: int = SoundBus.ensure(&"TestBus")
	assert_eq(AudioServer.get_bus_name(index), "TestBus")
	assert_eq(AudioServer.get_bus_send(index), &"Master")
	assert_eq(SoundBus.ensure(&"TestBus"), index)
	AudioServer.remove_bus(index)


func test_loops_cover_the_whole_sound() -> void:
	var rain: AudioStreamWAV = SoundBus.looping("res://assets/audio/loops/rain.wav")
	assert_eq(rain.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_almost_eq(float(rain.loop_end) / rain.mix_rate, rain.get_length(), 0.001)


func test_performance_of_finding_a_bus() -> void:
	SoundBus.ensure(SoundBus.RACE)
	var work: Callable = func() -> void:
		for _number: int in 1000:
			SoundBus.ensure(SoundBus.RACE)
	assert_lt(Fixtures.time_ms(work), 10.0, "a thousand times")
