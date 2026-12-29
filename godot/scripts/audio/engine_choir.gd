class_name EngineChoir
extends Node
## The engines that can be heard: the player's own and the nearest opponents'. Each keeps its
## voice for as long as it stays among the nearest.

const VOICES = 6

var _voices: Array[EngineVoice] = []


## Sets up the voices; none of them has a car yet.
func _init() -> void:
	name = "EngineChoir"
	for number: int in VOICES:
		var voice := EngineVoice.new(number)
		_voices.append(voice)
		add_child(voice)


## Play the engines as heard by the player at a place.
func play(
		cars: Array[CarState], player: CarState, ears: Transform3D, delta: float
) -> void:
	_voices[0].car = player
	_voices[0].play_tone(EngineTone.new(player), delta)
	assign(nearest_rivals(cars, player, ears.origin))
	for number: int in range(1, VOICES):
		var car: CarState = _voices[number].car
		var tone: EngineTone = null
		if car != null:
			tone = EngineTone.from_afar(car, ears, player.velocity())
		_voices[number].play_tone(tone, delta)


## The cars each voice is playing, or null for none.
func voiced_cars() -> Array[CarState]:
	var playing: Array[CarState] = []
	for voice: EngineVoice in _voices:
		playing.append(voice.car)
	return playing


## The opponents that get a voice, nearest first.
func nearest_rivals(
		cars: Array[CarState], player: CarState, ears: Vector3
) -> Array[CarState]:
	var spot := Vector2(ears.x, ears.z)
	var heard: Array[CarState] = []
	for car: CarState in cars:
		if car == player or car.is_parked:
			continue
		if car.position.distance_to(spot) < EngineTone.HEARING_RANGE:
			heard.append(car)
	heard.sort_custom(
			func(a: CarState, b: CarState) -> bool:
				return (
						a.position.distance_squared_to(spot)
						< b.position.distance_squared_to(spot)
				)
	)
	return heard.slice(0, VOICES - 1)


## Give every car in the list a voice, leaving those that have one alone.
func assign(near: Array[CarState]) -> void:
	for number: int in range(1, VOICES):
		if _voices[number].car not in near:
			_voices[number].car = null
	for car: CarState in near:
		if car in voiced_cars():
			continue
		for number: int in range(1, VOICES):
			if _voices[number].car == null:
				_voices[number].car = car
				break
