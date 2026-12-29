class_name WallContact
extends RefCounted
## Keeps cars out of walls, stands, buildings and fences. A hit costs speed by how head-on it is;
## then the car lines up with the wall and slides along it.

const ALONG: Array[float] = [1.0, 0.5, 0.0, -0.5, -1.0]
const NOWHERE = Vector2.INF
## Clearance kept from a wall's face, in metres.
const GAP = 0.02
const HEAD_ON = 0.9

var _surface: TrackSurface
var _events: RaceEvents


## Needs the track's edges and somewhere to report hits.
func _init(surface: TrackSurface, events: RaceEvents) -> void:
	_surface = surface
	_events = events


## Where a car's outline would touch something solid at a position, or NOWHERE.
func find_touch(car: CarState, position: Vector2) -> Vector2:
	var half := Vector2(car.spec.length / 2.0 - 0.12, car.spec.half_width - 0.1)
	if _surface.is_clear(position, car.index, half.length()):
		return NOWHERE
	var ahead: Vector2 = car.forward() * half.x
	var across: Vector2 = car.right() * half.y
	for along: float in ALONG:
		for side: float in ALONG:
			var spot: Vector2 = position + ahead * along - across * side
			if _surface.is_solid(spot, car.index):
				return spot
	return NOWHERE


## Move a car to where it wants to go, or handle the wall in its way.
func move(car: CarState, target: Vector2) -> void:
	if car.is_ghost or find_touch(car, target) == NOWHERE:
		car.position = target
	elif find_touch(car, car.position) != NOWHERE and not _is_blocked(car, target):
		_brush(car, target)
	else:
		_hit(car, target)


## Whether the car's middle would enter something solid on the way to a position.
func _is_blocked(car: CarState, target: Vector2) -> bool:
	var halfway: Vector2 = (car.position + target) / 2.0
	return _surface.is_solid(target, car.index) or _surface.is_solid(halfway, car.index)


## Already touching the wall: keep driving and ease away from it.
func _brush(car: CarState, target: Vector2) -> void:
	car.position = target
	var touch: Vector2 = find_touch(car, target)
	if touch != NOWHERE:
		_make_sparks(car, touch)
		_scrape(car, touch)
		if not _back_out(car, target):
			var step: Vector2 = _surface.wall_normal(touch, car.index) * 0.08
			if not _surface.is_solid(target + step, car.index):
				car.position = target + step
	car.speed *= 0.998
	car.wall_time = 0.3


## Run into something: lose speed, line up with it and slide along.
func _hit(car: CarState, target: Vector2) -> void:
	var touch: Vector2 = find_touch(car, target)
	var normal: Vector2 = _surface.wall_normal(touch, car.index)
	var direction: float = -1.0 if car.speed < 0.0 else 1.0
	var into: float = maxf(0.0, -(car.forward() * direction).dot(normal))
	_make_sparks(car, touch)
	_lose_speed(car, touch, into)
	if into < HEAD_ON:
		var along: Vector2 = (car.forward() * direction + normal * into) * direction
		var turn: float = MathUtils.wrap_angle(atan2(along.x, -along.y) - car.heading)
		car.heading += turn * (1.0 if into < 0.5 else 0.35 + into * 0.6)
	var step: Vector2 = target - car.position
	_slide_to(car, car.position + step - normal * minf(0.0, step.dot(normal)), normal)
	car.wall_time = 0.3


## One loss of speed per impact, then light scraping.
func _lose_speed(car: CarState, touch: Vector2, into: float) -> void:
	var pace: float = absf(car.speed)
	if car.wall_pause <= 0.0 and into > 0.12:
		car.speed *= -0.15 if into > HEAD_ON else 1.0 - into * 0.55
		car.wall_pause = 0.35
		car.sound_pause = 0.25
		_events.make_sound(&"wall_hit", touch, minf(1.0, 0.25 + pace * into / 22.0))
		return
	car.speed *= 0.997
	_scrape(car, touch)


## Put a car beside the wall it slid along, just clear of it.
func _slide_to(car: CarState, spot: Vector2, normal: Vector2) -> void:
	if _back_out(car, spot):
		return
	for push: float in [0.04, 0.12, 0.25]:
		var moved: Vector2 = spot + normal * push
		if find_touch(car, moved) == NOWHERE and not _is_blocked(car, moved):
			car.position = moved
			return
	# Nowhere clear: ease off the wall a little at a time, never through it.
	for _step: int in 8:
		var eased: Vector2 = car.position + normal * 0.06
		if (
				find_touch(car, car.position) == NOWHERE
				or _surface.is_solid(eased, car.index)
		):
			return
		car.position = eased


## Move a car that reaches into a trackside wall back out to its face; false if that fails.
func _back_out(car: CarState, spot: Vector2) -> bool:
	var push: Vector2 = _wall_push(car, spot)
	if push == Vector2.ZERO:
		return false
	var moved: Vector2 = spot + push + push.normalized() * GAP
	if find_touch(car, moved) != NOWHERE:
		return false
	car.position = moved
	return true


## The shortest move that takes a car's outline out of a trackside wall.
func _wall_push(car: CarState, spot: Vector2) -> Vector2:
	var half := Vector2(car.spec.length / 2.0 - 0.12, car.spec.half_width - 0.1)
	var push: Vector2 = Vector2.ZERO
	var deepest: float = 0.0
	for along: float in ALONG:
		for across: float in ALONG:
			var offset: Vector2 = (
					car.forward() * half.x * along - car.right() * half.y * across
			)
			var index: int = _surface.index_beside(spot + offset, car.index)
			var side: float = _surface.smooth_side(spot + offset, index)
			var face: float = _surface.wall_face(index, side)
			var depth: float = absf(side) - face
			if face <= 0.0 or depth <= deepest:
				continue
			if depth < _surface.wall_thickness(index, side):
				deepest = depth
				push = _surface.path.rights[index] * -signf(side) * depth
	return push


## A scraping sound, not too often.
func _scrape(car: CarState, touch: Vector2) -> void:
	if car.sound_pause > 0.0 or absf(car.speed) <= 4.0:
		return
	_events.make_sound(&"wall_scrape", touch, minf(0.85, absf(car.speed) / 45.0))
	car.sound_pause = randf_range(0.2, 0.3)


## Remember where on the car's flank it touches, for the sparks.
func _make_sparks(car: CarState, touch: Vector2) -> void:
	if absf(car.speed) <= 4.0:
		return
	var away: Vector2 = touch - car.position
	var half: float = car.spec.length / 2.0
	car.spark_time = 0.12
	car.spark_spot = Vector2(
			clampf(away.dot(car.forward()), -half, half),
			car.spec.half_width * (1.0 if away.dot(car.right()) > 0.0 else -1.0)
	)
