class_name CarDent
extends RefCounted
## One dent in a car's body: which end or side it is on, where along it, and how bad it is.

enum Zone {
	NOSE,
	TAIL,
	LEFT,
	RIGHT,
}

var zone: Zone
## Distance across the end, or along the side, from the car's middle.
var at: float
var height: float
var is_major: bool
var random_seed: int


## Notes where the dent is, and rolls how it looks.
func _init(where: Zone, distance: float, major: bool) -> void:
	zone = where
	at = distance
	is_major = major
	height = randf_range(0.42, 0.54)
	random_seed = randi() % 1_000_000


## Whether it is in the nose or the tail rather than a side.
func is_end() -> bool:
	return zone == Zone.NOSE or zone == Zone.TAIL
