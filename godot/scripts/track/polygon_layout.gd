class_name PolygonLayout
extends RefCounted
## Builds a centreline from corner points joined by straights, each corner rounded to its radius.

const HEIGHT_SMOOTHING = 25
## A corner without a radius is meant to run straight through; any angle left there is eased with
## a bend this wide instead of a kink.
const EASING_RADIUS = 300.0
## Bends sharper than this (radians) are rounded.
const LEAST_BEND = 0.001

var _corners: Array
var _scale: float
var _ground: GroundShape
var _bridges: Array
var _line := Centreline.new()
## Rough outline: the points, whether each lies in a corner, and which corner it belongs to.
var _outline := PackedVector2Array()
var _in_corner: Array[bool] = []
var _corner_of: Array[int] = []


## Reads the corners from a track's shape; `ground` gives the heights.
func _init(shape: Dictionary, ground: GroundShape) -> void:
	_corners = shape["corners"]
	_scale = shape["scale"]
	_ground = ground
	_bridges = shape.get("bridges", [])


## The finished centreline.
func build() -> Centreline:
	var start_shift: int = 0
	for number: int in _corners.size():
		var middle: int = _round_corner(number)
		if number == 0:
			start_shift = middle
	_rotate_outline(start_shift)
	_resample()
	BridgeLayer.lay(_line, _bridges, _scale)
	_line.smoothing = HEIGHT_SMOOTHING
	_line.banks.resize(_line.points.size())
	return _line


## A corner's position in metres, x east and y north.
func _corner_point(number: int) -> Vector2:
	var corner: Dictionary = _corners[posmod(number, _corners.size())]
	return Vector2(corner["x"], corner["y"]) * _scale


## Add one rounded corner to the outline. Returns how far into the outline the start line lies when
## the corner is an eased bend, so that the line stays at the corner point.
func _round_corner(number: int) -> int:
	var point: Vector2 = _corner_point(number)
	var before: Vector2 = point - _corner_point(number - 1)
	var after: Vector2 = _corner_point(number + 1) - point
	var bend: float = before.normalized().angle_to(after.normalized())
	var radius: float = _corners[number]["radius"]
	var is_eased: bool = radius <= 0.0 and absf(bend) > LEAST_BEND
	var reach: float = (
			(EASING_RADIUS if is_eased else radius) * _scale * tan(absf(bend) / 2.0)
	)
	reach = minf(reach, minf(before.length(), after.length()) * 0.45)
	var steps: int = 0
	if reach > 0.0 and absf(bend) > LEAST_BEND:
		steps = _add_arc(
				number, point - before.normalized() * reach, before, bend, reach
		)
	else:
		_add_outline_point(point, true, number)
	if is_eased:
		for index: int in range(_in_corner.size() - steps - 1, _in_corner.size()):
			_in_corner[index] = false
	_in_corner[-1] = false
	return steps >> 1 if is_eased else 0


## Add the arc of one corner to the outline; returns its number of steps.
func _add_arc(
		number: int, start: Vector2, before: Vector2, bend: float, reach: float
) -> int:
	var radius: float = reach / tan(absf(bend) / 2.0)
	var centre: Vector2 = (
			start + before.normalized().orthogonal() * -signf(bend) * radius
	)
	var steps: int = maxi(2, roundi(radius * absf(bend)))
	for step: int in steps + 1:
		var spoke: Vector2 = (start - centre).rotated(bend * step / steps)
		_add_outline_point(centre + spoke, true, number)
	return steps


## Add one point to the outline.
func _add_outline_point(point: Vector2, in_corner: bool, number: int) -> void:
	_outline.append(point)
	_in_corner.append(in_corner)
	_corner_of.append(number)


## Move the first points of the outline to its end, so that it begins on the start line.
func _rotate_outline(shift: int) -> void:
	_outline = _outline.slice(shift) + _outline.slice(0, shift)
	_in_corner = _in_corner.slice(shift) + _in_corner.slice(0, shift)
	_corner_of = _corner_of.slice(shift) + _corner_of.slice(0, shift)


## Fill the outline with points a metre apart, take their ground heights and name the stretches.
func _resample() -> void:
	var stretch_start: int = 0
	var stretch: int = 0
	for index: int in _outline.size():
		if (
				_in_corner[index] != _in_corner[stretch]
				or _corner_of[index] != _corner_of[stretch]
		):
			_name_stretch(stretch, stretch_start)
			stretch = index
			stretch_start = _line.points.size()
		var from: Vector2 = _outline[index]
		var to: Vector2 = _outline[(index + 1) % _outline.size()]
		var steps: int = maxi(1, roundi(from.distance_to(to)))
		for step: int in steps:
			var point: Vector2 = from.lerp(to, float(step) / steps)
			_line.points.append(Vector2(point.x, -point.y))
			_line.heights.append(_ground.height_at(point / _scale))
	_name_stretch(stretch, stretch_start)


## Name the stretch of centreline that belongs to one part of the outline.
func _name_stretch(outline_index: int, first: int) -> void:
	var corner: Dictionary = _corners[_corner_of[outline_index]]
	var title: String = (
			corner["name"] if _in_corner[outline_index] else corner["exit_name"]
	)
	_line.add_section(first, _line.points.size() - 1, title)
