class_name TrackSurface
extends RefCounted
## What a car finds at a place beside the track: tarmac, kerb, gravel or grass, its height, and
## anything solid. Everything is worked out from the distance to the centreline.

enum Kind {
	ASPHALT,
	CURB,
	GRAVEL,
	GRASS,
}

## Bends tighter than these (1/m) have kerbs, and gravel on the outside.
const CURB_BEND = 1.0 / 220.0
const GRAVEL_BEND = 1.0 / 70.0
const CURB_EDGE = 7.7
const GRAVEL_EDGE = 20.0
## Distances from the centreline that apply to a track 6 m either side of it; wider tracks push
## them out by the difference.
const STANDARD_HALF_WIDTH = 6.0
const PIT_WALL = 9.2
const PIT_WALL_THICKNESS = 1.4
const PIT_LANE_EDGE = 21.0
const STAND_FRONT = 15.0
const STAND_BACK = 33.0
const FENCE = 37.0
const WALL_THICKNESS = 1.6
const APRON_WIDTH = 5.0
## The land takes over from the road's own level between these distances.
const SHOULDER = 4.0
const BLEND_EDGE = 36.0
## Cars reach at most this many centreline points either way.
const CLEAR_REACH = 6

var path: TrackPath
var ground: GroundGrid

var _half: float
var _extra: float
## Per centreline point, how far out the first solid thing is on each side, near that point.
var _clear_left := PackedFloat32Array()
var _clear_right := PackedFloat32Array()


## Lays out the edges, runoff and walls beside a path.
func _init(track_path: TrackPath, ground_grid: GroundGrid) -> void:
	path = track_path
	ground = ground_grid
	_half = path.definition.half_width
	_extra = _half - STANDARD_HALF_WIDTH
	_clear_left = _measure_clearance(-1.0)
	_clear_right = _measure_clearance(1.0)


## The distance from the centreline to the face of the wall on one side, or 0 without one.
func wall_face(index: int, side: float) -> float:
	var track: TrackDefinition = path.definition
	if track.is_street or (track.is_oval and side > 0.0):
		return _half
	if side * track.pit_side(index, path.count) > 0.0:
		return PIT_WALL + _extra
	return 0.0


## How thick the wall on one side is.
func wall_thickness(index: int, side: float) -> float:
	var is_pit: bool = wall_face(index, side) > _half
	return PIT_WALL_THICKNESS if is_pit else WALL_THICKNESS


## The kind of ground at a side distance from a centreline point.
func kind_at(index: int, side: float) -> Kind:
	var away: float = absf(side)
	var bend: float = path.curvatures[index]
	var track: TrackDefinition = path.definition
	if away < _half:
		return Kind.ASPHALT
	if track.is_street or track.is_oval:
		var is_apron: bool = track.is_oval and side < 0.0 and away < _half + APRON_WIDTH
		return Kind.ASPHALT if is_apron else Kind.GRASS
	if away < CURB_EDGE and absf(bend) > CURB_BEND:
		return Kind.CURB
	if side * track.pit_side(index, path.count) > 0.0 and away < PIT_LANE_EDGE + _extra:
		return Kind.ASPHALT
	if absf(bend) > GRAVEL_BEND and side * bend < 0.0 and away < GRAVEL_EDGE:
		return Kind.GRAVEL
	return Kind.GRASS


## The height of the ground at a position, given its nearest centreline point.
func height_at(position: Vector2, index: int) -> float:
	var road: float = path.road_height(position, index)
	var away: float = absf(path.side_of(position, index))
	var shoulder: float = _half + SHOULDER
	if away <= shoulder:
		return road
	if path.is_bridge(index):
		return ground.height_at(position)
	var share: float = clampf((away - shoulder) / (BLEND_EDGE - shoulder), 0.0, 1.0)
	return lerpf(road, ground.height_at(position), MathUtils.ease_in_out(share))


## Whether something solid stands at a position near a centreline point.
func is_solid(position: Vector2, near_index: int) -> bool:
	var index: int = index_beside(position, near_index)
	return _is_solid_at(index, smooth_side(position, index))


## Whether everything within reach of a position is clear, judged without testing every spot.
func is_clear(position: Vector2, index: int, reach: float) -> bool:
	var side: float = path.side_of(position, index)
	return side - reach > -_clear_left[index] and side + reach < _clear_right[index]


## How far out from the centreline is open, up to the first solid thing on one side.
func open_width(index: int, side: float) -> float:
	return _clear_right[index] if side > 0.0 else _clear_left[index]


## The centreline point level with a position a few metres from another one.
func index_beside(position: Vector2, near_index: int) -> int:
	var along: float = (position - path.points[near_index]).dot(
			path.forwards[near_index]
	)
	return posmod(near_index + roundi(along / path.spacing), path.count)


## The distance to the right of the centreline, blended between the two nearest points so that it
## runs smoothly along the track.
func smooth_side(position: Vector2, index: int) -> float:
	var along: float = (position - path.points[index]).dot(path.forwards[index])
	var next: int = (index + (1 if along >= 0.0 else path.count - 1)) % path.count
	var share: float = minf(1.0, absf(along) / path.spacing)
	return lerpf(path.side_of(position, index), path.side_of(position, next), share)


## The direction away from whatever is solid beside a position: towards the track.
func wall_normal(position: Vector2, near_index: int) -> Vector2:
	var index: int = index_beside(position, near_index)
	return path.rights[index] * -signf(path.side_of(position, index))


## Whether the pit building stands beside a centreline point.
func has_pit_building(index: int) -> bool:
	if path.definition.pit == null:
		return false
	var start: int = path.count + int(path.definition.shape["pit"]["start"]) + 100
	return index > start and index < path.count - 40


## Whether something solid stands at a side distance from a centreline point.
func _is_solid_at(index: int, side: float) -> bool:
	var away: float = absf(side)
	var face: float = wall_face(index, side)
	if face > 0.0 and away >= face and away < face + wall_thickness(index, side):
		return true
	if path.definition.is_street:
		return false
	return away >= _scenery_face(index, side) and _is_scenery_at(index, side, away)


## The distance to the building, stand or fence on one side.
func _scenery_face(index: int, side: float) -> float:
	if path.definition.stand_at(index, path.count, side) != null:
		return STAND_FRONT + _extra
	if (
			side * path.definition.pit_side(index, path.count) > 0.0
			and has_pit_building(index)
	):
		return PIT_LANE_EDGE + _extra
	return FENCE + _extra


## Whether a distance past the scenery's face is still inside it rather than behind it.
func _is_scenery_at(index: int, side: float, away: float) -> bool:
	if away >= FENCE + _extra:
		return true
	return away < STAND_BACK + _extra and _scenery_face(index, side) < FENCE + _extra


## For every centreline point, the distance to the first solid thing near it on one side.
func _measure_clearance(side: float) -> PackedFloat32Array:
	var faces := PackedFloat32Array()
	for index: int in path.count:
		var face: float = wall_face(index, side)
		var scenery: float = (
				INF if path.definition.is_street else _scenery_face(index, side)
		)
		faces.append(minf(face if face > 0.0 else INF, scenery))
	var nearest := PackedFloat32Array()
	for index: int in path.count:
		var least: float = INF
		for step: int in range(-CLEAR_REACH, CLEAR_REACH + 1):
			least = minf(least, faces[posmod(index + step, path.count)])
		nearest.append(least)
	return nearest
