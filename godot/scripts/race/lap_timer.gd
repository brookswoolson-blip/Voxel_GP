class_name LapTimer
extends RefCounted
## Counts the player's laps and times them. The first crossing of the line starts the clock.

enum Crossing {
	NONE,
	STARTED,
	LAP_DONE,
}

## Points either side of the start line within which a crossing is looked for.
const LINE_ZONE = 80
## Share of a lap that has to be covered before the next crossing counts.
const LEAST_LAP = 0.85
## Seconds of driving the wrong way before the driver is told.
const WRONG_WAY_AFTER = 0.8

var lap: int = 0
var lap_time: float = 0.0
## The time of the last finished lap, or -1.
var last_lap: float = -1.0

var _count: int
var _covered: int = 0
var _wrong_way: float = 0.0


## Prepares for a track with this many centreline points.
func _init(point_count: int) -> void:
	_count = point_count


## Follow the player's car for a tick; reports whether it crossed the line.
func update(car: CarState, delta: float) -> Crossing:
	_covered += car.index_step
	if car.index_step < 0 and car.speed > 3.0:
		_wrong_way = minf(_wrong_way + delta, 3.0)
	else:
		_wrong_way = maxf(_wrong_way - delta * 2.0, 0.0)
	var crossing: Crossing = _find_crossing(car)
	if crossing != Crossing.NONE:
		if crossing == Crossing.LAP_DONE:
			last_lap = lap_time
		lap += 1
		lap_time = 0.0
		_covered = 0
	if lap > 0:
		lap_time += delta
	return crossing


## Whether to warn the driver of going the wrong way.
func is_wrong_way() -> bool:
	return _wrong_way > WRONG_WAY_AFTER


## Whether the car has just passed the start line forwards.
func _find_crossing(car: CarState) -> Crossing:
	var came_from_end: bool = car.last_index > _count - LINE_ZONE
	if not came_from_end or car.index >= LINE_ZONE or car.index_step <= 0:
		return Crossing.NONE
	if lap == 0:
		return Crossing.STARTED
	return Crossing.LAP_DONE if _covered > _count * LEAST_LAP else Crossing.NONE
