class_name EngineTone
extends RefCounted
## How one car's engine sounds from where the listener is: its pitch, loudness, brightness and
## side. The pitch is the firing frequency, which follows the engine speed.

const PATH = "res://data/engine_sounds.json"
const HEARING_RANGE = 250.0
const SOUND_SPEED = 343.0
const FULL_VOLUME_DISTANCE = 7.0
const LEAST_CUTOFF = 250.0
const MOST_CUTOFF = 14000.0

static var _data: Dictionary = {}

var kind: String
## Playback speed of the engine's recorded loop.
var pitch: float = 1.0
var volume: float = 0.0
var noise_volume: float = 0.0
## Loudness of the tyres, compared with the engine.
var squeal_volume: float = 0.0
var squeal_pitch: float = 1.0
## Frequencies above this are cut off.
var cutoff: float = LEAST_CUTOFF
## From -1, left, to 1, right.
var pan: float = 0.0

var _frequency: float


## Every kind of engine sound.
static func sounds() -> Dictionary:
	if _data.is_empty():
		_data = JsonFile.read(PATH)
	return _data["sounds"]


## The sound of another car, heard by a listener facing some way and moving with the player.
static func from_afar(car: CarState, ears: Transform3D, moving: Vector2) -> EngineTone:
	var tone := EngineTone.new(car)
	var away: Vector3 = MathUtils.to_world(car.position, car.height) - ears.origin
	var distance: float = maxf(away.length(), 1.0)
	var fade: float = clampf((HEARING_RANGE - distance) / 50.0, 0.0, 1.0)
	tone.volume *= minf(1.0, FULL_VOLUME_DISTANCE / distance) * fade
	tone.cutoff /= 1.0 + distance / 150.0
	tone.pan = clampf(away.dot(ears.basis.x) / distance, -1.0, 1.0) * 0.85
	# The head shadows sounds from behind, which arrive duller and a little quieter.
	var behind: float = clampf(away.dot(ears.basis.z) / distance, 0.0, 1.0)
	tone.cutoff *= 1.0 - 0.5 * behind
	tone.volume *= 1.0 - 0.22 * behind
	var parting: float = (car.velocity() - moving).dot(
			Vector2(away.x, away.z) / distance
	)
	tone.pitch *= clampf(SOUND_SPEED / (SOUND_SPEED + parting), 0.8, 1.25)
	tone.cutoff = clampf(tone.cutoff, LEAST_CUTOFF, MOST_CUTOFF)
	return tone


## Listens to a car, starting from its engine at idle.
func _init(car: CarState) -> void:
	kind = car.spec.engine_sound
	var sound: Dictionary = sounds()[kind]
	var throttle: float = car.throttle
	var revs: float = inverse_lerp(car.spec.idle_rpm, car.spec.redline, car.rpm)
	revs = clampf(revs, 0.0, 1.0)
	_frequency = car.rpm / 60.0 * float(sound["fires_per_rev"])
	volume = 0.055 + 0.03 * throttle
	if sound["electric"]:
		volume = 0.04 * minf(revs * 4.0, 1.0) * (0.6 + 0.4 * throttle)
	cutoff = _frequency * float(sound["brightness"]) * (0.45 + 0.75 * throttle)
	if kind == "rotary":
		cutoff *= 0.8 + 0.9 * revs
	noise_volume = float(sound["noise"]) * (0.4 + 0.8 * throttle)
	_listen_to_tyres(car.slip)
	_finish(sound["level"])


## The squeal of sliding tyres. The curve keeps a small slide faint, so that the squeal has room to
## grow as the tyres slide more.
func _listen_to_tyres(slip: float) -> void:
	var squeal: Dictionary = _data["squeal"]
	squeal_volume = float(squeal["volume"]) * pow(slip, float(squeal["curve"]))
	squeal_pitch = float(squeal["lowest_pitch"]) + float(squeal["pitch_rise"]) * slip


## Turn the frequency into a playback speed. The loops hold a quarter of the firing frequency.
func _finish(level: float) -> void:
	pitch = maxf(_frequency / 4.0 / float(_data["loop_hz"]), 0.05)
	noise_volume /= level
	cutoff = clampf(cutoff, LEAST_CUTOFF, MOST_CUTOFF)
	volume *= level
