class_name DriverInput
extends RefCounted
## What a driver does with the pedals and the wheel for one tick.

var throttle: float
var brake: float
## From -1 (left) to 1 (right).
var steer: float
## Whether the wheel follows at once, as with a stick, or ramps, as with keys.
var is_analog: bool
## Held on the grid: the car does not move at all.
var is_held: bool = false


## Sitting on the brakes until the lights go out.
static func held() -> DriverInput:
	var input := DriverInput.new(0.0, 1.0)
	input.is_held = true
	return input


## Sets the pedals (0 to 1) and the wheel (-1 left to 1 right).
func _init(
		throttle_share: float = 0.0,
		brake_share: float = 0.0,
		steer_share: float = 0.0,
		analog: bool = false
) -> void:
	throttle = throttle_share
	brake = brake_share
	steer = steer_share
	is_analog = analog
