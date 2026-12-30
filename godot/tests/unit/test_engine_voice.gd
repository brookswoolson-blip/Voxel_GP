extends GutTest
## Checks one engine's player.

var _voice: EngineVoice


func before_each() -> void:
	_voice = add_child_autofree(EngineVoice.new(9))


func after_each() -> void:
	AudioServer.remove_bus(AudioServer.get_bus_index("EngineVoice9"))


func test_it_has_its_own_filter_and_panner() -> void:
	var bus: int = AudioServer.get_bus_index("EngineVoice9")
	assert_eq(AudioServer.get_bus_effect_count(bus), 2)
	assert_eq(AudioServer.get_bus_send(bus), SoundBus.RACE)


func test_a_tone_starts_and_silence_stops_it() -> void:
	var player: AudioStreamPlayer = _voice.get_child(0)
	assert_false(player.playing)
	_voice.play_tone(EngineTone.new(Fixtures.car("miata")), 0.1)
	assert_true(player.playing)
	for _frame: int in 60:
		_voice.play_tone(null, 0.1)
	assert_false(player.playing)


func test_the_pitch_follows() -> void:
	var car: CarState = Fixtures.car("miata")
	_voice.play_tone(EngineTone.new(car), 0.1)
	car.rpm = 6000.0
	var tone := EngineTone.new(car)
	for _frame: int in 60:
		_voice.play_tone(tone, 0.016)
	assert_almost_eq(
			(_voice.get_child(0) as AudioStreamPlayer).pitch_scale, tone.pitch, 0.01
	)


func test_the_squeal_swells_rather_than_jumps() -> void:
	var car: CarState = Fixtures.car("miata")
	var squeal: AudioStreamPlayer = _voice.get_child(2)
	for _frame: int in 60:
		_voice.play_tone(EngineTone.new(car), 0.016)
	var before: float = squeal.volume_db
	car.slip = 1.0
	_voice.play_tone(EngineTone.new(car), 0.016)
	var first: float = squeal.volume_db
	for _frame: int in 60:
		_voice.play_tone(EngineTone.new(car), 0.016)
	assert_gt(first, before)
	assert_lt(first, squeal.volume_db - 6.0, "well short of full after one frame")


func test_performance_of_a_frame() -> void:
	var tone := EngineTone.new(Fixtures.car("miata"))
	var work: Callable = func() -> void:
		for _frame: int in 600:
			_voice.play_tone(tone, 0.016)
	assert_lt(Fixtures.time_ms(work), 40.0, "a hundred frames of six voices")
