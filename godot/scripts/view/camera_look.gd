class_name CameraLook
extends RefCounted
## Turns the chase camera round the car the way the right stick points, and back behind the car
## when the stick is let go. The angle speeds up and slows down smoothly, without overshooting.
## Either way round, it stops just short of the middle of the car's front and never crosses it.

## The angle from straight ahead, clockwise in radians. It never passes the limit either way.
var angle: float = 0.0

## How fast the angle is changing, in radians per second.
var _speed: float = 0.0
## The furthest it turns to either side, just short of half a turn.
var _limit: float
## With the stick this near to straight down, the view keeps to the side of the car it is on.
var _side_hold: float
## Roughly how long a turn takes: with the stick fully over, just past its slack, and let go.
var _full_seconds: float
var _gentle_seconds: float
var _return_seconds: float


## Reads how quickly to turn.
func _init() -> void:
	var tuning: Dictionary = InputBindings.tuning()
	_limit = PI * float(tuning["look_limit"])
	_side_hold = tuning["look_side_hold"]
	_full_seconds = tuning["look_seconds"]
	_gentle_seconds = tuning["gentle_look_seconds"]
	_return_seconds = tuning["return_seconds"]


## Move on towards where the stick points: up is ahead, right is right, down is
## behind, seen from just beside the middle of the car's front.
func turn(stick: Vector2, delta: float) -> void:
	var target: float = 0.0
	var seconds: float = _return_seconds
	if stick != Vector2.ZERO:
		target = _angle_for(stick)
		seconds = lerpf(_gentle_seconds, _full_seconds, minf(1.0, stick.length()))
	_ease_towards(target, seconds, delta)


## Straight ahead again at once.
func reset() -> void:
	angle = 0.0
	_speed = 0.0


## The angle the stick asks for. A stick held down wavers from side to side, so once the view is
## well round one side of the car it stays on that side.
func _angle_for(stick: Vector2) -> float:
	var wanted: float = atan2(stick.x, -stick.y)
	var is_down: bool = absf(wanted) > PI - _side_hold
	if is_down and absf(angle) > PI / 2.0:
		return signf(angle) * _limit
	return clampf(wanted, -_limit, _limit)


## One step of a spring that settles without swinging past. It goes round behind the car, never
## across its front.
func _ease_towards(target: float, seconds: float, delta: float) -> void:
	var stiffness: float = 2.0 / seconds
	var gap: float = angle - target
	var pull: float = (_speed + stiffness * gap) * delta
	var fade: float = exp(-stiffness * delta)
	_speed = (_speed - stiffness * pull) * fade
	angle = clampf(target + (gap + pull) * fade, -_limit, _limit)
