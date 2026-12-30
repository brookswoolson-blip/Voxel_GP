class_name EngineVoice
extends Node
## Plays one car's engine: its tone, a rush of air, and its tyres, through a filter and a panner
## of its own.

const ENGINES = "res://assets/audio/engines"
const LOOPS = "res://assets/audio/loops"
const SILENCE = 0.0005
## How quickly the sound moves towards what it should be, per second.
const CHASE_RATE = 20.0

var car: CarState

var _filter := AudioEffectLowPassFilter.new()
var _panner := AudioEffectPanner.new()
var _tone := AudioStreamPlayer.new()
var _noise := AudioStreamPlayer.new()
var _squeal := AudioStreamPlayer.new()
var _kind: String = ""
var _volume: float = 0.0
var _squeal_volume: float = 0.0


## Builds the sound bus with the filter and panner of voice `number`.
func _init(number: int) -> void:
	name = "EngineVoice%d" % number
	var bus := StringName(name)
	var index: int = SoundBus.ensure(bus, SoundBus.RACE)
	while AudioServer.get_bus_effect_count(index) > 0:
		AudioServer.remove_bus_effect(index, 0)
	AudioServer.add_bus_effect(index, _filter)
	AudioServer.add_bus_effect(index, _panner)
	_noise.stream = SoundBus.looping(LOOPS.path_join("noise.wav"))
	_squeal.stream = SoundBus.looping(LOOPS.path_join("tyre_squeal.wav"))
	for player: AudioStreamPlayer in [_tone, _noise, _squeal]:
		player.bus = bus
		player.volume_db = -80.0
		add_child(player)


## Sound like this, or fade out if there is nothing to hear.
func play_tone(tone: EngineTone, delta: float) -> void:
	var share: float = minf(1.0, delta * CHASE_RATE)
	_volume = lerpf(_volume, tone.volume if tone != null else 0.0, share)
	if tone == null:
		if _volume < SILENCE:
			_stop()
		else:
			_tone.volume_db = linear_to_db(_volume)
		return
	if tone.kind != _kind:
		_start(tone)
	_tone.pitch_scale = lerpf(_tone.pitch_scale, tone.pitch, share)
	_filter.cutoff_hz = lerpf(_filter.cutoff_hz, tone.cutoff, share)
	_panner.pan = lerpf(_panner.pan, tone.pan, share)
	_tone.volume_db = linear_to_db(maxf(_volume, SILENCE))
	_noise.volume_db = linear_to_db(maxf(_volume * tone.noise_volume, SILENCE))
	_squeal_volume = lerpf(_squeal_volume, tone.squeal_volume, share)
	_squeal.volume_db = linear_to_db(maxf(_volume * _squeal_volume, SILENCE))
	_squeal.pitch_scale = lerpf(_squeal.pitch_scale, tone.squeal_pitch, share)


## Change to another kind of engine, from silence.
func _start(tone: EngineTone) -> void:
	_kind = tone.kind
	_volume = 0.0
	_squeal_volume = 0.0
	_squeal.pitch_scale = tone.squeal_pitch
	_tone.stream = SoundBus.looping(ENGINES.path_join(tone.kind + ".wav"))
	_tone.pitch_scale = tone.pitch
	for player: AudioStreamPlayer in [_tone, _noise, _squeal]:
		player.volume_db = -80.0
		player.play()


## Fall silent until another car needs the voice.
func _stop() -> void:
	if _kind.is_empty():
		return
	_kind = ""
	for player: AudioStreamPlayer in [_tone, _noise, _squeal]:
		player.stop()
