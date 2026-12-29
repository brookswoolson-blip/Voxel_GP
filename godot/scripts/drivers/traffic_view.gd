class_name TrafficView
extends RefCounted
## What a CPU driver makes of the cars around: which way to pass, who to leave room for, and how
## fast it can go without running into the car ahead.

const NONE = INF
## How far to the side of a car ahead a driver aims to pass it.
const PASSING_ROOM = 3.4

## Sideways place to pass a car ahead at, or NONE.
var passing_side: float = NONE
## Sideways place that makes room for a car overlapping this one, or NONE.
var yielding_side: float = NONE
var speed_limit: float = INF
var is_chasing: bool = false
## The stretch of road left free by the cars alongside.
var free_from: float = -INF
var free_to: float = INF

var _car: CarState
var _path: TrackPath
var _edge: float
var _side: float
var _braking: float


## Looks at the road from one car. `braking` is how hard it can brake.
func _init(car: CarState, path: TrackPath, edge: float, braking: float) -> void:
	_car = car
	_path = path
	_edge = edge
	_braking = braking
	_side = path.side_of(car.position, car.index)


## Take in every other car.
func look_at_cars(cars: Array[CarState]) -> void:
	var sight: float = 45.0 + maxf(0.0, _car.speed)
	for rival: CarState in cars:
		if rival == _car:
			continue
		var steps: int = MathUtils.loop_steps(_car.index, rival.index, _path.count)
		var ahead: float = steps * _path.spacing
		if ahead < sight and ahead > -45.0:
			var rival_side: float = _path.side_of(rival.position, _car.index)
			_note_alongside(rival, ahead, rival_side)
			_note_ahead(rival, ahead, rival_side)


## Keep a place on the road clear of the cars alongside.
func keep_clear(wanted: float) -> float:
	if free_from >= free_to:
		return wanted
	return clampf(clampf(wanted, free_from, free_to), -_edge - 0.2, _edge + 0.2)


## A car alongside: hold this side of it with a little air between.
func _note_alongside(rival: CarState, ahead: float, rival_side: float) -> void:
	var apart: float = rival_side - _side
	var lengths: float = (_car.spec.length + rival.spec.length) / 2.0
	var reach: float = lengths + 2.0 + maxf(0.0, _car.speed - rival.speed) * 0.4
	if absf(ahead) >= reach or absf(apart) >= 5.0:
		return
	var room: float = (
			_car.spec.half_width + rival.spec.half_width + 0.6 - 1.1 * _car.aggression
	)
	if apart > 0.0:
		free_to = minf(free_to, rival_side - room)
	else:
		free_from = maxf(free_from, rival_side + room)
	if absf(ahead) < 5.0 and absf(apart) < room - 0.3:
		var away: float = -1.0 if apart >= 0.0 else 1.0
		yielding_side = clampf(_side + away * 2.6, -_edge - 0.2, _edge + 0.2)


## A car ahead: dive for the gap beside it, and keep a distance it is safe to brake in.
func _note_ahead(rival: CarState, ahead: float, rival_side: float) -> void:
	var apart: float = absf(rival_side - _side)
	if ahead >= 5.0 and ahead < 30.0 and apart < 2.7:
		is_chasing = true
		if rival.speed < _car.speed + 6.0:
			var right: float = rival_side + PASSING_ROOM
			var left: float = rival_side - PASSING_ROOM
			var gap: float = right if absf(right) <= absf(left) else left
			passing_side = clampf(gap, -_edge - 0.2, _edge + 0.2)
	if ahead > 0.0 and apart < _car.spec.half_width + rival.spec.half_width + 0.4:
		var space: float = ahead - (_car.spec.length + rival.spec.length) / 2.0
		space -= 1.5 + 0.3 * (1.0 - _car.aggression) * _car.speed
		var braking: float = _braking * (1.0 + 0.6 * _car.aggression)
		var rival_speed: float = maxf(rival.speed, 0.0)
		var safe: float = sqrt(rival_speed ** 2 + 2.0 * braking * maxf(0.0, space))
		speed_limit = minf(speed_limit, safe)
