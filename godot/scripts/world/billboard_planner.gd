class_name BillboardPlanner
extends RefCounted
## Finds places for billboards: just outside the fence of a circuit, on the outside of the next
## bend, turned towards the cars that come. Streets have no room for them.

## Metres behind the fence, in front of the first trees.
const BEHIND_FENCE = 4.0
## Half of the widest billboard and a little more, in metres.
const HALF_WIDTH = 8.5
const LOOK_AHEAD = 150.0
## Degrees; more would bring one end through the fence.
const TURN = 22.0
const LEAST_APART = 70.0
## Land much higher or lower than the road would hide a billboard, or leave it in the air.
const MOST_CLIMB = 7.0
const TRY_EVERY = 10.0

var _surface: TrackSurface
var _path: TrackPath
var _fence: FenceLine
var _style: Dictionary
var _places: Array[AdvertPlace] = []


## Takes the track's edges and the billboards' part of the adverts file.
func _init(surface: TrackSurface, style: Dictionary) -> void:
	_surface = surface
	_path = surface.path
	_fence = FenceLine.new(surface)
	_style = style


## Every billboard's place, in order round the lap.
func places() -> Array[AdvertPlace]:
	_places.clear()
	if _path.definition.is_street:
		return _places
	var gap: float = _style["spacing"]
	for number: int in int(_path.length / gap):
		_place_near(number * gap, gap / 2.0)
	return _places


## Put one billboard at the first good spot along a stretch, if there is any.
func _place_near(start: float, reach: float) -> void:
	for step: int in int(reach / TRY_EVERY):
		var index: int = int((start + step * TRY_EVERY) / _path.spacing) % _path.count
		var outside: int = _outside_of_bend(index)
		for side: int in [outside, -outside]:
			var foot: Vector2 = _path.point_beside(
					index, side * (_fence.distance() + BEHIND_FENCE)
			)
			if _is_free(index, side) and _has_room(foot, index):
				_places.append(_stand(foot, index, side))
				return


## The side the cars point at in the next bend: -1 for left, 1 for right.
func _outside_of_bend(index: int) -> int:
	var bend: float = 0.0
	for step: int in int(LOOK_AHEAD / _path.spacing):
		bend += _path.curvatures[(index + step) % _path.count]
	return -1 if bend > 0.0 else 1


## Whether there is only grass between the track and the fence, along the whole billboard. A wall
## or a grandstand would hide it.
func _is_free(index: int, side: int) -> bool:
	var reach: int = ceili(HALF_WIDTH / _path.spacing)
	for beside: int in [index - reach, index, index + reach]:
		var place: int = posmod(beside, _path.count)
		if (
				_path.definition.stand_at(place, _path.count, side) != null
				or _surface.wall_face(place, side) > 0.0
				or not _fence.is_here(place, side)
		):
			return false
	return true


## Whether a spot is away from the rest of the track and other billboards, on fairly level land.
func _has_room(foot: Vector2, index: int) -> bool:
	var nearest: int = _path.nearest_anywhere(foot)
	if foot.distance_to(_path.points[nearest]) < _fence.distance() + BEHIND_FENCE / 2.0:
		return false
	if absf(_surface.ground.height_at(foot) - _path.heights[index]) > MOST_CLIMB:
		return false
	for other: AdvertPlace in _places:
		var place := Vector2(other.transform.origin.x, other.transform.origin.z)
		if place.distance_to(foot) < LEAST_APART:
			return false
	return true


## The billboard on its legs, turned a little towards the cars that come.
func _stand(foot: Vector2, index: int, side: int) -> AdvertPlace:
	var facing: Vector2 = (
			_path.rights[index] * -side * cos(deg_to_rad(TURN))
			- _path.forwards[index] * sin(deg_to_rad(TURN))
	)
	var height: float = _surface.ground.height_at(foot) + _style["foot"]
	return AdvertPlace.standing(
			MathUtils.to_world(foot, height), facing, _style["voxel_size"]
	)
