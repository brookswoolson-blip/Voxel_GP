class_name Breakdown
extends RefCounted
## Cars that fail during a race: each CPU car has a small chance of it. A broken car coasts, pulls
## off the track where there is room, and parks.

const CHANCE = 0.02
const PULL_OFF_ROAD = 9.0
const PULL_OFF_STREET = 4.5
## A car that still hasn't got off the track after this long is let through the barrier.
const PATIENCE = 12.0

var _surface: TrackSurface
var _path: TrackPath


## Needs to know the edges of the track, where broken cars park.
func _init(surface: TrackSurface) -> void:
	_surface = surface
	_path = surface.path


## Decide at the start whether and where in the race a CPU car will fail, as centreline points
## covered.
func plan(car: CarState, laps: int) -> void:
	car.breakdown_at = INF
	if not car.is_player and randf() < CHANCE:
		car.breakdown_at = _path.count * randf_range(0.3, maxf(0.3, laps - 0.3))


## A car fails now, for this reason.
func start(car: CarState, reason: String) -> void:
	if car.is_broken:
		return
	car.is_broken = true
	car.broken_reason = reason
	car.broken_time = 0.0
	var side: float = _path.side_of(car.position, car.index)
	var direction: float = 1.0 if side >= 0.0 else -1.0
	var is_street: bool = _path.definition.is_street
	var edge: float = _path.definition.half_width
	edge += PULL_OFF_STREET if is_street else PULL_OFF_ROAD
	if is_street:
		car.is_ghost = not car.is_player
	elif not _is_free(car, direction, edge):
		if _is_free(car, -direction, edge):
			direction = -direction
		else:
			car.is_ghost = not car.is_player
	car.pull_off_side = direction * edge
	car.target_side = side


## What a broken car's driver does: coast to the side and stop there.
func drive(car: CarState, delta: float) -> DriverInput:
	car.broken_time += delta
	car.target_side = move_toward(car.target_side, car.pull_off_side, delta * 3.0)
	var side: float = _path.side_of(car.position, car.index)
	var is_there: bool = absf(side - car.pull_off_side) < 1.2
	var is_off: bool = absf(side) > _path.definition.half_width + 1.2
	if car.speed < 0.4 and (is_there or (is_off and car.speed < 0.1)):
		car.is_parked = true
		car.speed = 0.0
	if car.broken_time > PATIENCE and not is_there:
		car.is_ghost = true
	var is_stopping: bool = (
			is_there or (is_off and absf(side) > absf(car.pull_off_side) - 2.0)
	)
	var input := DriverInput.new()
	input.throttle = 1.0 if not is_stopping and car.speed < 4.0 else 0.0
	input.brake = 1.0 if is_stopping or car.speed > 22.0 else 0.0
	input.steer = _steer(car)
	return input


## Steer towards the side of the track.
func _steer(car: CarState) -> float:
	var steps: int = maxi(3, roundi((6.0 + absf(car.speed) * 0.6) / _path.spacing))
	var target: Vector2 = _path.point_beside(
			(car.index + steps) % _path.count, car.target_side
	)
	var away: Vector2 = target - car.position
	var turn: float = MathUtils.wrap_angle(atan2(away.x, -away.y) - car.heading)
	return clampf(turn * 2.4, -1.0, 1.0)


## Whether the next stretch beside the track is free of walls, out to where the car would park.
func _is_free(car: CarState, direction: float, edge: float) -> bool:
	for distance: int in range(6, 70, 4):
		var index: int = (car.index + roundi(distance / _path.spacing)) % _path.count
		for share: float in [0.2, 0.6, 1.0]:
			var side: float = (
					lerpf(_path.definition.half_width, edge, share) * direction
			)
			if _surface.is_solid(_path.point_beside(index, side), index):
				return false
	return true
