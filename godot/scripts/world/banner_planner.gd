class_name BannerPlanner
extends RefCounted
## Finds places for banners: on the wire above the walls of streets and ovals, on the pit
## building, and on the fence round the grounds. The sides of the track take turns.

const VOXELS_WIDE = 192.0
## Metres a banner hangs in front of what holds it.
const IN_FRONT = 0.12
const ABOVE_WALL = 0.3
const ABOVE_GROUND = 0.35
const ON_PIT_BUILDING = 2.8
## How far a bend may bring the middle of a banner away from the wire behind it.
const MOST_BEND = 0.35
const TRY_EVERY = 6.0
## Metres kept free either side of the marker boards, which stand on the walls of streets.
const BOARD_ROOM = 7.0

var _surface: TrackSurface
var _path: TrackPath
var _fence: FenceLine
var _style: Dictionary
var _boards: Array[Vector3i] = []


## Takes the track's edges and the banners' part of the adverts file.
func _init(surface: TrackSurface, style: Dictionary) -> void:
	_surface = surface
	_path = surface.path
	_fence = FenceLine.new(surface)
	_style = style
	_boards = BrakeBoards.new(surface).places()


## Every banner's place, in order round the lap.
func places() -> Array[AdvertPlace]:
	var found: Array[AdvertPlace] = []
	var is_street: bool = _path.definition.is_street
	var gap: float = _style["street_spacing" if is_street else "spacing"]
	for number: int in int(_path.length / gap):
		var first: int = 1 if number % 2 == 0 else -1
		var place: AdvertPlace = _find_near(number * gap, gap - TRY_EVERY, first)
		if place != null:
			found.append(place)
	return found


## The first good place along a stretch, on one side if possible.
func _find_near(start: float, reach: float, first_side: int) -> AdvertPlace:
	for side: int in [first_side, -first_side]:
		for step: int in int(reach / TRY_EVERY / 2.0):
			var index: int = int((start + step * TRY_EVERY) / _path.spacing)
			var place: AdvertPlace = _place_at(index % _path.count, side)
			if place != null:
				return place
	return null


## A banner beside a centreline point, or null if there is nothing straight to hang it on.
func _place_at(index: int, side: int) -> AdvertPlace:
	var is_wall: bool = _is_on_wall(index, side)
	var voxel: float = _style["wall_voxel_size" if is_wall else "voxel_size"]
	var reach: int = _reach(index, side, voxel)
	var from: int = posmod(index - reach, _path.count)
	var to: int = (index + reach) % _path.count
	var spots := PackedVector3Array()
	for place: int in [from, index, to]:
		if _is_on_wall(place, side) != is_wall or not _can_hold(place, side):
			return null
		spots.append(_hook(place, side))
	var bend: float = _bend(spots)
	if bend > MOST_BEND or (is_wall and _is_near_board(index, side)):
		return null
	var inwards: Vector3 = MathUtils.to_world(_path.rights[index] * -side, 0.0)
	var forward: Vector3 = inwards * (IN_FRONT + bend)
	return AdvertPlace.hanging(spots[0] + forward, spots[2] + forward, inwards, voxel)


## How many points either way a banner reaches; the outside of a bend is longer than the road.
func _reach(index: int, side: int, voxel: float) -> int:
	var stretch: float = _hook(posmod(index - 1, _path.count), side).distance_to(
			_hook((index + 1) % _path.count, side)
	)
	return maxi(1, ceili(VOXELS_WIDE * voxel / maxf(stretch, 0.1)))


## How far the middle of three spots is from the line between the others, seen from above.
func _bend(spots: PackedVector3Array) -> float:
	var level := Vector3(1.0, 0.0, 1.0)
	var middle: Vector3 = (spots[0] + spots[2]) / 2.0
	return (spots[1] * level).distance_to(middle * level)


## Whether the wall is right beside the road here, with wire on top.
func _is_on_wall(index: int, side: int) -> bool:
	return _surface.wall_face(index, side) == _path.definition.half_width


## Whether something here can hold a banner that is seen from the track.
func _can_hold(index: int, side: int) -> bool:
	if _is_on_wall(index, side) or _is_on_pit_building(index, side):
		return true
	return (
			_path.definition.stand_at(index, _path.count, side) == null
			and _path.definition.pit_side(index, _path.count) != side
			and _fence.is_here(index, side)
	)


## Whether the pit building stands on this side.
func _is_on_pit_building(index: int, side: int) -> bool:
	return (
			_surface.has_pit_building(index)
			and _path.definition.pit_side(index, _path.count) == side
	)


## The height and place of a banner's lower edge beside a centreline point.
func _hook(index: int, side: int) -> Vector3:
	var half: float = _path.definition.half_width
	var edge: float = _path.heights[index] + side * half * _path.banks[index]
	if _is_on_wall(index, side):
		var is_oval: bool = _path.definition.is_oval
		var wall: float = (
				BarrierBuilder.OVAL_WALL if is_oval else BarrierBuilder.STREET_WALL
		)
		var wire: float = half + _surface.wall_thickness(index, side) / 2.0
		return MathUtils.to_world(
				_path.point_beside(index, side * wire), edge + wall + ABOVE_WALL
		)
	if _is_on_pit_building(index, side):
		var front: float = (
				TrackSurface.PIT_LANE_EDGE + half - TrackSurface.STANDARD_HALF_WIDTH
		)
		return MathUtils.to_world(
				_path.point_beside(index, side * front), edge + ON_PIT_BUILDING
		)
	return _fence.foot(index, side) + Vector3.UP * ABOVE_GROUND


## Whether a marker board stands on the wall here.
func _is_near_board(index: int, side: int) -> bool:
	for board: Vector3i in _boards:
		var steps: int = absi(MathUtils.loop_steps(index, board.x, _path.count))
		if board.y == side and steps * _path.spacing < BOARD_ROOM:
			return true
	return false
