class_name CameraLook
extends RefCounted
## Swings the chase camera round the car as far as the right stick is pushed left or right, and
## back behind the car when the stick is let go. The angle speeds up and slows down smoothly. It
## stops just short of the car's centreline in front, so it never crosses to the other side there.

## The angle from straight ahead, clockwise in radians. It never passes the limit either way.
var angle: float = 0.0

## How fast the angle is changing, in radians per second.
var _speed: float = 0.0
## The angle with the stick fully over, just short of half a turn.
var _limit: float
## Roughly how long a turn takes with the stick pushed, and once it is let go.
var _look_seconds: float
var _return_seconds: float


## Reads how far and how quickly to turn.
func _init() -> void:
	var tuning: Dictionary = InputBindings.tuning()
	_limit = deg_to_rad(tuning["look_limit_degrees"])
	_look_seconds = tuning["look_seconds"]
	_return_seconds = tuning["return_seconds"]


## Move on towards the angle the stick asks for: the further left or right, the further round.
func turn(stick: Vector2, delta: float) -> void:
	var is_held: bool = stick != Vector2.ZERO
	var target: float = clampf(stick.x, -1.0, 1.0) * _limit
	_ease_towards(target, _look_seconds if is_held else _return_seconds, delta)


## Straight ahead again at once.
func reset() -> void:
	angle = 0.0
	_speed = 0.0


## One step of a spring that settles without swinging past. From one side to the other it goes
## round behind the car, never across its front.
func _ease_towards(target: float, seconds: float, delta: float) -> void:
	var stiffness: float = 2.0 / seconds
	var gap: float = angle - target
	var pull: float = (_speed + stiffness * gap) * delta
	var fade: float = exp(-stiffness * delta)
	_speed = (_speed - stiffness * pull) * fade
	angle = clampf(target + (gap + pull) * fade, -_limit, _limit)
