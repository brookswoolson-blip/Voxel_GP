class_name SegmentLayout
extends RefCounted
## Builds a centreline from a list of straights and arcs, as given in a circuit's fact sheet.

const HEIGHT_SMOOTHING = 45
const BANK_SMOOTHING = 25

var _line := Centreline.new()
var _length: float
var _segments: Array
var _x: Array[float] = [0.0]
var _y: Array[float] = [0.0]
var _heading: float = 0.0
var _segment_ends: Array[int] = [0]


## Reads the segments from a track's shape.
func _init(shape: Dictionary) -> void:
	_length = shape["length"]
	_segments = shape["segments"]


## The finished centreline.
func build() -> Centreline:
	var turn_scale: float = _turn_scale()
	for segment: Dictionary in _segments:
		_walk(segment, turn_scale)
		_segment_ends.append(_x.size() - 1)
	_close_loop()
	_set_heights()
	_set_banks()
	_line.smoothing = HEIGHT_SMOOTHING
	return _line


## The arcs must add up to whole turns, or the lap ends at the wrong heading: any shortfall is
## shared among them in proportion to their angle.
func _turn_scale() -> float:
	var total: float = 0.0
	for segment: Dictionary in _segments:
		total += segment.get("degrees", 0.0)
	return 1.0 if is_zero_approx(total) else roundf(total / 360.0) * 360.0 / total


## Follow one straight or arc in steps of about a metre.
func _walk(segment: Dictionary, turn_scale: float) -> void:
	var turn: float = 0.0
	var length: float = segment.get("length", 0.0)
	var steps: int = int(length)
	if segment["type"] == "arc":
		turn = deg_to_rad(segment["degrees"] * turn_scale)
		length = absf(turn) * segment["radius"]
		steps = maxi(2, roundi(length))
	for step: int in steps:
		_heading += turn / steps
		_x.append(_x[-1] + sin(_heading) * length / steps)
		_y.append(_y[-1] - cos(_heading) * length / steps)


## Spread the gap between the end and the start along the lap, and scale it to its true length.
func _close_loop() -> void:
	var count: int = _x.size() - 1
	var walked: PackedFloat64Array = _walked_lengths()
	var total: float = walked[count]
	_line.spacing = _length / total
	for index: int in count:
		var share: float = walked[index] / total
		var x: float = (_x[index] - _x[count] * share) * _line.spacing
		var y: float = (_y[index] - _y[count] * share) * _line.spacing
		_line.points.append(Vector2(x, y))


## Distance walked up to each point.
func _walked_lengths() -> PackedFloat64Array:
	var lengths := PackedFloat64Array([0.0])
	for index: int in range(1, _x.size()):
		var step: float = sqrt(
				(_x[index] - _x[index - 1]) ** 2 + (_y[index] - _y[index - 1]) ** 2
		)
		lengths.append(lengths[-1] + step)
	return lengths


## Ease the height from each segment's end to the next one's.
func _set_heights() -> void:
	var height: float = 0.0
	for number: int in _segments.size():
		var first: int = _segment_ends[number]
		var last: int = _segment_ends[number + 1]
		var next: float = _segments[number]["end_height"]
		for index: int in range(first, last):
			var share: float = float(index - first) / maxi(1, last - first)
			_line.heights.append(lerpf(height, next, MathUtils.ease_in_out(share)))
		height = next


## Bank each segment, eased from one to the next, and name it.
func _set_banks() -> void:
	var count: int = _line.points.size()
	var banks := PackedFloat32Array()
	banks.resize(count)
	for number: int in _segments.size():
		var first: int = _segment_ends[number]
		var last: int = mini(_segment_ends[number + 1], count - 1)
		_line.add_section(first, last, _segments[number]["name"])
		for index: int in range(first, last + 1):
			banks[index] = deg_to_rad(_segments[number]["bank"])
	_line.banks = MathUtils.smooth_loop(banks, BANK_SMOOTHING)
