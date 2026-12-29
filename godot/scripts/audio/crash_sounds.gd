class_name CrashSounds
extends Node
## Plays the sounds of hits and scrapes from where they happen, never the same take twice in a
## row.

const FOLDER = "res://assets/audio/effects"
const TAKES: Dictionary[StringName, int] = {
	&"wall_hit": 5,
	&"wall_scrape": 6,
	&"car_tap": 4,
	&"car_minor": 4,
	&"car_major": 4,
	&"car_scrape": 5,
}
const PLAYERS = 12
const REACH = 45.0
const LEAST_VOLUME = 0.03
const LOUDNESS = 0.5

var _last_takes: Dictionary[StringName, int] = {}
var _players: Array[AudioStreamPlayer3D] = []
var _next: int = 0


## How loud a sound is after travelling some metres.
static func loudness_at(volume: float, distance: float) -> float:
	return volume * maxf(0.0, 1.0 - distance / REACH)


## Sets up one player for each sound.
func _init() -> void:
	name = "CrashSounds"
	SoundBus.ensure(SoundBus.RACE)
	for _number: int in PLAYERS:
		var player := AudioStreamPlayer3D.new()
		player.bus = SoundBus.RACE
		player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		_players.append(player)
		add_child(player)


## Play a sound at a place, if it is near enough to hear.
func play(kind: StringName, spot: Vector3, volume: float, ears: Vector3) -> void:
	var loudness: float = loudness_at(volume, spot.distance_to(ears))
	if loudness < LEAST_VOLUME:
		return
	var player: AudioStreamPlayer3D = _players[_next]
	_next = (_next + 1) % PLAYERS
	player.stream = load("%s/%s_%d.wav" % [FOLDER, kind, pick_take(kind)])
	player.position = spot
	player.volume_db = linear_to_db(loudness * LOUDNESS)
	player.pitch_scale = randf_range(0.93, 1.07)
	player.play()


## A random take of a sound, other than the last one.
func pick_take(kind: StringName) -> int:
	var takes: int = TAKES[kind]
	var last: int = _last_takes.get(kind, 0)
	var take: int = randi_range(1, takes)
	if take == last:
		take = take % takes + 1
	_last_takes[kind] = take
	return take
