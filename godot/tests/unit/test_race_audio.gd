extends GutTest
## Checks the sounds of a whole race.

var _race: RaceSession
var _audio: RaceAudio


func before_each() -> void:
	_race = Fixtures.session("lime", "arcade", 3)
	_audio = add_child_autofree(RaceAudio.new(_race))


func test_rain_is_only_heard_when_it_rains() -> void:
	var rain: AudioStreamPlayer = _audio.get_child(2)
	_race.weather.rain = 0.0
	_audio.follow(Transform3D.IDENTITY, 0.016)
	assert_false(rain.playing)
	_race.weather.rain = 0.7
	_audio.follow(Transform3D.IDENTITY, 0.016)
	assert_true(rain.playing)
	assert_almost_eq(db_to_linear(rain.volume_db), RaceAudio.RAIN_VOLUME, 0.001)


func test_race_sounds_are_played() -> void:
	_race.events.make_sound(&"wall_hit", Vector2(1.0, 1.0), 1.0)
	assert_not_null((_audio.get_child(1).get_child(0) as AudioStreamPlayer3D).stream)


func test_silence_behind_a_menu() -> void:
	var bus: int = AudioServer.get_bus_index(SoundBus.RACE)
	_audio.set_silent(true)
	assert_true(AudioServer.is_bus_mute(bus))
	_audio.set_silent(false)
	assert_false(AudioServer.is_bus_mute(bus))


func test_performance_of_a_frame() -> void:
	var work: Callable = func() -> void:
		for _frame: int in 60:
			_audio.follow(Transform3D.IDENTITY, 0.016)
	assert_lt(Fixtures.time_ms(work) / 60.0, 1.0, "one frame")
