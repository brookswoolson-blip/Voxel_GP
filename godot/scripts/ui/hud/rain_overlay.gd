class_name RainOverlay
extends Control
## Streaks of rain across the view, fanning out from the middle as the car speeds up.

const MOST_DROPS = 320
const COLOUR = Color(0.84, 0.86, 0.89, 0.3)
const FULL_SPEED = 60.0
const HORIZON = 0.34

var _drops := PackedVector3Array()
var _rain: float = 0.0
var _share: float = 0.0


## Scatters the drops over the view.
func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


## Draws one short streak per drop.
func _draw() -> void:
	var length: float = size.y * 0.018
	for drop: Vector3 in _drops:
		var motion: Vector2 = _motion_of(drop).normalized()
		var tail: Vector2 = motion * length * drop.z * (1.0 + _share)
		var place := Vector2(drop.x, drop.y) * size
		draw_line(place, place - tail, COLOUR, 2.0)


## Let the rain fall for a moment at a car's speed.
func fall(rain: float, speed: float, delta: float) -> void:
	visible = rain > 0.01
	if not visible:
		return
	_share = minf(1.0, absf(speed) / FULL_SPEED)
	_rain = rain
	_drops.resize(int(MOST_DROPS * clampf(_rain, 0.0, 1.0)))
	for number: int in _drops.size():
		var drop: Vector3 = _drops[number]
		var motion: Vector2 = _motion_of(drop) * delta
		drop += Vector3(motion.x, motion.y, 0.0)
		if drop.z == 0.0 or drop.y > 1.0 or drop.x < 0.0 or drop.x > 1.0:
			drop = Vector3(
					randf(), randf_range(-0.1, 0.5 + 0.4 * _share), randf_range(0.8, 1.4)
			)
		_drops[number] = drop
	queue_redraw()


## How a drop moves across the view, in views per second.
func _motion_of(drop: Vector3) -> Vector2:
	var out := Vector2(drop.x - 0.5, drop.y - HORIZON)
	return Vector2(out.x * _share * 3.2, 1.1 * drop.z + maxf(0.0, out.y) * _share * 3.0)
