class_name StreetGrid
extends RefCounted
## Finds real places, given by latitude and longitude, on a circuit whose streets are straighter
## than the real ones. The corners of the real streets are known in both. A place keeps its true
## distance to the nearest street on each side, so buildings line up with the circuit's streets.

const METRES_PER_DEGREE = 111_320.0
## The two triangles of a block, by its corners in order round the edge.
const TRIANGLES: Array[Vector3i] = [Vector3i(0, 1, 2), Vector3i(0, 2, 3)]

var _columns: PackedFloat32Array
var _rows: PackedFloat32Array
## Metres east and north of the first corner, row by row.
var _corners := PackedVector2Array()
var _first: Vector2
var _shrink: float


## The distance to show from a block's near side for a place at a share of its real width.
static func keep_distance(share: float, real_width: float, shown_width: float) -> float:
	if share < 0.5:
		return minf(share * real_width, shown_width / 2.0)
	return shown_width - minf((1.0 - share) * real_width, shown_width / 2.0)


## Takes the layout's streets ("x" from west to east, "y" from south to north) and the corners
## of the real streets as [latitude, longitude], row by row.
func _init(data: Dictionary) -> void:
	_columns = PackedFloat32Array(data["x"])
	_rows = PackedFloat32Array(data["y"])
	var start: Array = data["corners"][0][0]
	_first = Vector2(start[1], start[0])
	_shrink = cos(deg_to_rad(_first.y))
	for row: Array in data["corners"]:
		for corner: Array in row:
			_corners.append(_to_metres(corner[0], corner[1]))


## The layout place of a latitude and longitude, or INF if it is outside the known streets.
func locate(latitude: float, longitude: float) -> Vector2:
	var place: Vector2 = _to_metres(latitude, longitude)
	for row: int in _rows.size() - 1:
		for column: int in _columns.size() - 1:
			var block: PackedVector2Array = _block_at(column, row)
			var share: Vector2 = _share_in(block, place)
			if share == Vector2.INF:
				continue
			var low := Vector2(_columns[column], _rows[row])
			var high := Vector2(_columns[column + 1], _rows[row + 1])
			var shown: Vector2 = high - low
			var real: Vector2 = _size_at(block, share)
			return (
					low
					+ Vector2(
							keep_distance(share.x, real.x, shown.x),
							keep_distance(share.y, real.y, shown.y)
					)
			)
	return Vector2.INF


## Metres east and north of the first corner. The subtraction comes first, in full precision.
func _to_metres(latitude: float, longitude: float) -> Vector2:
	return Vector2(
			(longitude - _first.x) * METRES_PER_DEGREE * _shrink,
			(latitude - _first.y) * METRES_PER_DEGREE
	)


## The corners of a block: south-west, south-east, north-east and north-west.
func _block_at(column: int, row: int) -> PackedVector2Array:
	var start: int = row * _columns.size() + column
	var next: int = start + _columns.size()
	return [
		_corners[start],
		_corners[start + 1],
		_corners[next + 1],
		_corners[next],
	]


## How far across and up a block a place is, from 0 to 1, or INF if it is outside.
func _share_in(block: PackedVector2Array, place: Vector2) -> Vector2:
	for triangle: Vector3i in TRIANGLES:
		var first: Vector2 = block[triangle.y] - block[triangle.x]
		var second: Vector2 = block[triangle.z] - block[triangle.x]
		var area: float = first.cross(second)
		if absf(area) < 1.0:
			continue
		var from: Vector2 = place - block[triangle.x]
		var along_first: float = from.cross(second) / area
		var along_second: float = first.cross(from) / area
		if minf(along_first, along_second) < 0.0 or along_first + along_second > 1.0:
			continue
		if triangle == TRIANGLES[0]:
			return Vector2(along_first + along_second, along_second)
		return Vector2(along_first, along_first + along_second)
	return Vector2.INF


## The real width and depth of a block, measured through a place in it.
func _size_at(block: PackedVector2Array, share: Vector2) -> Vector2:
	return Vector2(
			lerpf(block[0].distance_to(block[1]), block[3].distance_to(block[2]), share.y),
			lerpf(block[0].distance_to(block[3]), block[1].distance_to(block[2]), share.x)
	)
