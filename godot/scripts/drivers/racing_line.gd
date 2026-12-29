class_name RacingLine
extends RefCounted
## Where on the road the CPU drivers drive: the distance right of the centreline at every point.

const STREET_LIMIT = 2.8
const ROAD_LIMIT = 4.2
const BEND_REACH = 35
## Passes of the least-curvature search: spacing of the neighbours in metres, and repeats.
const PASSES: Array[Vector2i] = [
	Vector2i(40, 120),
	Vector2i(20, 120),
	Vector2i(10, 80),
	Vector2i(5, 40),
]


## How far from the centreline a driver goes.
static func limit(path: TrackPath) -> float:
	return STREET_LIMIT if path.definition.is_street else ROAD_LIMIT


## The line for Arcade handling: outside before a corner, inside at its apex.
static func from_bends(path: TrackPath) -> PackedFloat32Array:
	var bends: PackedFloat32Array = MathUtils.smooth_loop(path.curvatures, BEND_REACH)
	var most: float = limit(path)
	var line := PackedFloat32Array()
	for index: int in path.count:
		var ahead: float = bends[(index + 45) % path.count]
		line.append(clampf(380.0 * bends[index] - 240.0 * ahead, -most, most))
	return line


## The line for the tyre models: the smoothest path the road's width allows, found by moving each
## point again and again towards the curvature-free blend of its neighbours.
static func least_curvature(path: TrackPath) -> PackedFloat32Array:
	var line := PackedFloat32Array()
	line.resize(path.count)
	# The current path, kept up to date so that neighbours needn't be worked out again.
	var spots: PackedVector2Array = path.points.duplicate()
	for search: Vector2i in PASSES:
		var reach: int = maxi(1, roundi(search.x / path.spacing))
		for _repeat: int in search.y:
			_relax(path, line, spots, reach)
	return line


## One sweep of the search with neighbours a number of points apart.
static func _relax(
		path: TrackPath, line: PackedFloat32Array, spots: PackedVector2Array, reach: int
) -> void:
	var count: int = path.count
	var most: float = limit(path)
	var points: PackedVector2Array = path.points
	var rights: PackedVector2Array = path.rights
	for index: int in count:
		var near: Vector2 = spots[index - reach] + spots[(index + reach) % count]
		var far: Vector2 = spots[index - 2 * reach] + spots[(index + 2 * reach) % count]
		var target: Vector2 = (4.0 * near - far) / 6.0
		var side: float = clampf(
				(target - points[index]).dot(rights[index]), -most, most
		)
		line[index] = side
		spots[index] = points[index] + rights[index] * side
