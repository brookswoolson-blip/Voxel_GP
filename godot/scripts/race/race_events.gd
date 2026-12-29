class_name RaceEvents
extends RefCounted
## Things that happen during a race which the sound, the screen and the car models react to.

signal sound_made(kind: StringName, position: Vector2, volume: float)
signal note_posted(text: String, priority: int)
signal message_flashed(text: String)
signal car_dented(car: CarState)


## A crash or scrape was heard at a place on the map.
func make_sound(kind: StringName, position: Vector2, volume: float) -> void:
	sound_made.emit(kind, position, volume)


## A small notice at the bottom of the screen. Lower priorities are shown first.
func post_note(text: String, priority: int = 1) -> void:
	note_posted.emit(text, priority)


## A large message in the middle of the screen.
func flash_message(text: String) -> void:
	message_flashed.emit(text)


## A car's bodywork has changed.
func report_dent(car: CarState) -> void:
	car_dented.emit(car)
