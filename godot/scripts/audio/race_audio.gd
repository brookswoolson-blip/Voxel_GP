class_name RaceAudio
extends Node
## All the sounds of a race: engines, crashes and rain.

const RAIN_VOLUME = 0.14

var _session: RaceSession
var _engines := EngineChoir.new()
var _crashes := CrashSounds.new()
var _rain := AudioStreamPlayer.new()
var _ears: Transform3D


## Sets up the engines, the crash sounds and the rain of a race.
func _init(session: RaceSession) -> void:
	name = "RaceAudio"
	_session = session
	SoundBus.ensure(SoundBus.RACE)
	_rain.stream = SoundBus.looping("res://assets/audio/loops/rain.wav")
	_rain.bus = SoundBus.RACE
	for child: Node in [_engines, _crashes, _rain]:
		add_child(child)
	session.events.sound_made.connect(_on_sound_made)


## Play everything as heard from the camera.
func follow(ears: Transform3D, delta: float) -> void:
	_ears = ears
	_engines.play(_session.cars, _session.player, ears, delta)
	var rain: float = clampf(_session.weather.rain / Weather.STEADY_RAIN, 0.0, 1.4)
	_rain.volume_db = linear_to_db(maxf(rain * RAIN_VOLUME, 0.0001))
	if rain > 0.0 and not _rain.playing:
		_rain.play()
	elif rain <= 0.0:
		_rain.stop()


## Silence the race while a menu is open.
func set_silent(silent: bool) -> void:
	AudioServer.set_bus_mute(SoundBus.ensure(SoundBus.RACE), silent)


## A hit or a scrape somewhere on the track.
func _on_sound_made(kind: StringName, position: Vector2, volume: float) -> void:
	var spot: Vector3 = MathUtils.to_world(position, _ears.origin.y - 1.5)
	_crashes.play(kind, spot, volume, _ears.origin)
