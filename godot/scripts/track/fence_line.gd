class_name FenceLine
extends RefCounted
## Where the wire fence round the grounds of a circuit stands. Street circuits have none.

## How much nearer another part of the track may be before the fence gives way to it.
const SLACK = 0.4
const SUNK = 0.1

var _surface: TrackSurface
var _path: TrackPath
var _distance: float


## Takes the track's edges.
func _init(surface: TrackSurface) -> void:
	_surface = surface
	_path = surface.path
	var extra: float = _path.definition.half_width - TrackSurface.STANDARD_HALF_WIDTH
	_distance = TrackSurface.FENCE + extra


## How far the fence is from the centreline.
func distance() -> float:
	return _distance


## Where the fence stands beside a centreline point.
func spot(index: int, side: float) -> Vector2:
	return _path.point_beside(index, side * _distance)


## Whether the fence's place is really that far from every part of the track.
func is_here(index: int, side: float) -> bool:
	if _path.definition.is_street:
		return false
	var place: Vector2 = spot(index, side)
	var nearest: int = _path.nearest_anywhere(place)
	var apart: float = place.distance_to(_path.points[nearest])
	return apart > place.distance_to(_path.points[index]) - SLACK


## The foot of the fence.
func foot(index: int, side: float) -> Vector3:
	var place: Vector2 = spot(index, side)
	return MathUtils.to_world(place, _surface.height_at(place, index) - SUNK)
