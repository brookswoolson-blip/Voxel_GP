class_name SurveyGrid
extends RefCounted
## Surveyed heights of real land on a square grid, in metres above its lowest place. They are used
## as they are: the land is as high in the game as it is in life.

var _corner: Vector2
var _step: float
var _columns: int
var _rows: int
var _heights: PackedFloat32Array
var _lowest: float = INF


## Takes the grid from its file's contents: rows from south to north, each from west to east.
func _init(data: Dictionary) -> void:
	_corner = Vector2(data["west"], data["south"])
	_step = data["step"]
	_columns = data["columns"]
	_heights = PackedFloat32Array(data["heights"])
	_rows = _heights.size() / _columns
	for height: float in _heights:
		_lowest = minf(_lowest, height)


## The height at a place (metres east, north), blended between the four nodes around it. Land
## beyond the grid is as high as the grid's edge.
func height_at(point: Vector2) -> float:
	var place: Vector2 = (point - _corner) / _step
	var x: float = clampf(place.x, 0.0, _columns - 1.0)
	var y: float = clampf(place.y, 0.0, _rows - 1.0)
	var column: int = mini(int(x), _columns - 2)
	var row: int = mini(int(y), _rows - 2)
	var node: int = row * _columns + column
	var south: float = lerpf(_heights[node], _heights[node + 1], x - column)
	node += _columns
	var north: float = lerpf(_heights[node], _heights[node + 1], x - column)
	return lerpf(south, north, y - row) - _lowest
