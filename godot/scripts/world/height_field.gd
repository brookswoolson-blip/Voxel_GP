class_name HeightField
extends RefCounted
## The height of the land every four metres: level with the road near the track, the hills
## further out. Under the road it is a little lower, so that it never pokes through.

const STEP = 4.0
const NODES = 513
## Nodes nearer to the track than this follow its shoulder.
const REACH = 40.0
const POINT_STEP = 4
const ROAD_COVER = 5.0
const SINK = 0.45

var heights := PackedFloat32Array()

var _surface: TrackSurface
var _nearest := PackedInt32Array()
var _apart := PackedFloat32Array()


## The map position of a node.
static func position_of(column: int, row: int) -> Vector2:
	return Vector2(column, row) * STEP - Vector2.ONE * GroundGrid.MAP_SIZE / 2.0


## Measures the land from the track outwards.
func _init(surface: TrackSurface) -> void:
	_surface = surface
	_find_nearest_points()
	heights.resize(NODES * NODES)
	for row: int in NODES:
		for column: int in NODES:
			heights[row * NODES + column] = _node_height(column, row)


## The height at a node.
func at(column: int, row: int) -> float:
	return heights[clampi(row, 0, NODES - 1) * NODES + clampi(column, 0, NODES - 1)]


## The way the ground faces at a node.
func normal_at(column: int, row: int) -> Vector3:
	var slope_x: float = (at(column - 1, row) - at(column + 1, row)) / (2.0 * STEP)
	var slope_z: float = (at(column, row - 1) - at(column, row + 1)) / (2.0 * STEP)
	return Vector3(slope_x, 1.0, slope_z).normalized()


## Lower the land by some depth in a rectangle, except where the road runs.
func lower(area: Rect2, depth: float) -> void:
	for row: int in NODES:
		for column: int in NODES:
			var node: int = row * NODES + column
			var is_road: bool = (
					_apart[node] < (_surface.path.definition.half_width + 3.0) ** 2
			)
			if not is_road and area.has_point(position_of(column, row)):
				heights[node] -= depth


## For every node near the track, find about the nearest centreline point.
func _find_nearest_points() -> void:
	_nearest.resize(NODES * NODES)
	_nearest.fill(-1)
	_apart.resize(NODES * NODES)
	_apart.fill(REACH * REACH)
	var reach: int = ceili(REACH / STEP)
	for index: int in range(0, _surface.path.count, POINT_STEP):
		var point: Vector2 = (
				_surface.path.points[index] + Vector2.ONE * GroundGrid.MAP_SIZE / 2.0
		)
		var middle := Vector2i((point / STEP).round())
		for row: int in range(
				maxi(0, middle.y - reach), mini(NODES, middle.y + reach + 1)
		):
			var down: float = (row * STEP - point.y) ** 2
			for column: int in range(
					maxi(0, middle.x - reach), mini(NODES, middle.x + reach + 1)
			):
				var apart: float = (column * STEP - point.x) ** 2 + down
				var node: int = row * NODES + column
				if apart < _apart[node]:
					_apart[node] = apart
					_nearest[node] = index


## Work out one node's height.
func _node_height(column: int, row: int) -> float:
	var position: Vector2 = position_of(column, row)
	var rough: int = _nearest[row * NODES + column]
	if rough < 0:
		return _surface.ground.height_at(position)
	var index: int = _surface.index_beside(position, rough)
	var away: float = absf(_surface.path.side_of(position, index))
	var cover: float = _surface.path.definition.half_width + ROAD_COVER
	if _surface.path.is_bridge(index):
		var land: float = _surface.ground.height_at(position)
		var road: float = _surface.path.heights[index]
		return minf(land, road - SINK) if away < cover else land
	var sunk: float = clampf((cover - away) / 4.0, 0.0, 1.0) * SINK
	return _surface.height_at(position, index) - sunk
