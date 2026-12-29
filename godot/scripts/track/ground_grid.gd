class_name GroundGrid
extends RefCounted
## The land around a circuit on a coarse grid: how high it is, and how far from the track.

const MAP_SIZE = 2048.0
const CELL = 16.0
const CELLS = 128
const NODES = CELLS + 1
## Every so many centreline points are compared when looking for the nearest.
const SEARCH_STEP = 12

var _heights := PackedFloat32Array()
var _distances := PackedFloat32Array()


## The rolling hills laid over the land, in metres.
static func hills(position: Vector2) -> float:
	var x: float = position.x + MAP_SIZE / 2.0
	var y: float = position.y + MAP_SIZE / 2.0
	return (
			sin(x * 0.0041 + 1.3) * cos(y * 0.0036 + 0.4) * 16.0
			+ sin((x + y) * 0.0093) * 6.0
			+ sin(x * 0.021 - y * 0.017) * 2.2
	)


## Measures the land around a path.
func _init(path: TrackPath, hill_scale: float) -> void:
	_heights.resize(NODES * NODES)
	_distances.resize(NODES * NODES)
	var shape := GroundShape.new(path.definition.ground)
	for row: int in NODES:
		for column: int in NODES:
			_measure_node(path, shape, hill_scale, column, row)


## The height of the land at a position.
func height_at(position: Vector2) -> float:
	return _blend(_heights, position)


## About how far a position is from the track.
func distance_at(position: Vector2) -> float:
	return _blend(_distances, position)


## Work out one grid node.
func _measure_node(
		path: TrackPath, shape: GroundShape, hill_scale: float, column: int, row: int
) -> void:
	var position := Vector2(column, row) * CELL - Vector2.ONE * MAP_SIZE / 2.0
	var nearest: int = 0
	var apart: float = INF
	for index: int in range(0, path.count, SEARCH_STEP):
		var squared: float = position.distance_squared_to(path.points[index])
		if squared < apart:
			apart = squared
			nearest = index
	var distance: float = sqrt(apart)
	var node: int = row * NODES + column
	_distances[node] = distance
	if shape.is_described():
		_heights[node] = shape.height_at(path.to_layout(position))
		return
	var hilliness: float = clampf((distance - 30.0) / 260.0, 0.0, 1.0) * hill_scale
	_heights[node] = path.heights[nearest] + (hills(position) + 3.0) * hilliness


## A grid value blended between the four nodes around a position.
func _blend(values: PackedFloat32Array, position: Vector2) -> float:
	var x: float = clampf((position.x + MAP_SIZE / 2.0) / CELL, 0.0, CELLS)
	var y: float = clampf((position.y + MAP_SIZE / 2.0) / CELL, 0.0, CELLS)
	var column: int = mini(int(x), CELLS - 1)
	var row: int = mini(int(y), CELLS - 1)
	var node: int = row * NODES + column
	var near: float = lerpf(values[node], values[node + 1], x - column)
	var far: float = lerpf(values[node + NODES], values[node + NODES + 1], x - column)
	return lerpf(near, far, y - row)
