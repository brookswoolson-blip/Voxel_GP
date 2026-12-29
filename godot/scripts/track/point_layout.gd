class_name PointLayout
extends RefCounted
## Builds a centreline from surveyed points (east, north, height).

const HEIGHT_SMOOTHING = 12

var _points: Array
var _start: int
var _sections: Array
var _line := Centreline.new()
## The centreline index each surveyed point became, counted from the start line.
var _placed: Array[int] = []


## Reads the surveyed points from a track's shape.
func _init(shape: Dictionary) -> void:
	_points = shape["points"]
	_start = int(shape["start_index"])
	_sections = shape["sections"]


## The finished centreline.
func build() -> Centreline:
	var total: float = 0.0
	for number: int in _points.size():
		total += _fill_gap(number)
	var count: int = _line.points.size()
	_line.spacing = total / count
	_line.smoothing = HEIGHT_SMOOTHING
	_line.banks.resize(count)
	for section: Dictionary in _sections:
		_add_section(section)
	return _line


## A surveyed point by its number from the start line, as east, height, south.
func _survey_point(number: int) -> Vector3:
	var point: Array = _points[(number + _start) % _points.size()]
	return Vector3(point[0], point[2], -point[1])


## The level distance from one surveyed point to the next. Vectors aren't exact enough here: the
## number of points a gap gets is this distance rounded.
func _survey_distance(number: int) -> float:
	var from: Array = _points[(number + _start) % _points.size()]
	var to: Array = _points[(number + 1 + _start) % _points.size()]
	return sqrt((to[0] - from[0]) ** 2 + (to[1] - from[1]) ** 2)


## Put points a metre apart from one surveyed point up to the next; returns the distance.
func _fill_gap(number: int) -> float:
	var from: Vector3 = _survey_point(number)
	var to: Vector3 = _survey_point(number + 1)
	var distance: float = _survey_distance(number)
	var steps: int = maxi(1, roundi(distance))
	_placed.append(_line.points.size())
	for step: int in steps:
		var point: Vector3 = from.lerp(to, float(step) / steps)
		_line.points.append(Vector2(point.x, point.z))
		_line.heights.append(point.y)
	return distance


## Name a stretch given by survey numbers; one that crosses the start line becomes two.
func _add_section(section: Dictionary) -> void:
	var first: int = _placed[posmod(int(section["from"]) - _start, _points.size())]
	var last: int = _placed[posmod(int(section["to"]) - _start, _points.size())]
	if last >= first:
		_line.add_section(first, last, section["name"])
		return
	_line.add_section(first, _line.points.size() - 1, section["name"])
	_line.add_section(0, last, section["name"])
