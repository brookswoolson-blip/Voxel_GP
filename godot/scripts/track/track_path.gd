class_name TrackPath
extends RefCounted
## The finished centreline of a circuit: a closed loop of points about a metre apart, centred on
## the map, with height, heading, curvature and banking at each.
##
## Positions are Vector2(x east, y south). A side or lateral distance is positive to the right.

const CURVE_REACH = 6
## How far round its last known point a moving car is looked for before searching the whole lap.
const LOCAL_REACH = 12

var definition: TrackDefinition
var count: int
var length: float
var spacing: float
var points: PackedVector2Array
var heights: PackedFloat32Array
var headings := PackedFloat32Array()
var curvatures := PackedFloat32Array()
## Rise per metre to the right.
var banks := PackedFloat32Array()
## 1 where the road is on a bridge, or empty where a circuit has none.
var decks: PackedByteArray
## Unit vectors along and to the right of the track.
var forwards := PackedVector2Array()
var rights := PackedVector2Array()
var sections: Array[TrackSection]
## What was added to the layout's own coordinates to centre the circuit.
var offset: Vector2


## The centreline of any of the three kinds of layout.
static func _make_line(track: TrackDefinition) -> Centreline:
	match track.layout:
		"segments":
			return SegmentLayout.new(track.shape).build()
		"points":
			return PointLayout.new(track.shape).build()
	return PolygonLayout.new(track.shape, GroundShape.new(track.ground)).build()


## Builds the centreline and measures its headings, bends and heights.
func _init(track: TrackDefinition) -> void:
	definition = track
	var line: Centreline = _make_line(track)
	count = line.points.size()
	spacing = line.spacing
	length = count * spacing
	sections = line.sections
	decks = line.decks
	points = _centre(line.points)
	heights = HeightProfile.build(line)
	_measure_headings()
	_measure_curvatures()
	for bank: float in line.banks:
		banks.append(tan(bank))


## The point at a distance to the right of a centreline point.
func point_beside(index: int, side: float) -> Vector2:
	return points[index] + rights[index] * side


## How far a position is to the right of the centreline, measured at one centreline point.
func side_of(position: Vector2, index: int) -> float:
	return (position - points[index]).dot(rights[index])


## The nearest centreline point, given a recent one. It looks around the recent one first, and
## through the whole lap if that finds nothing close.
func nearest(position: Vector2, recent: int) -> int:
	var best: int = _nearest_among(
			position, recent - LOCAL_REACH, recent + LOCAL_REACH, 1
	)
	var reach: float = definition.half_width + 12.0
	if position.distance_squared_to(points[best]) < reach * reach:
		return best
	return nearest_anywhere(position)


## The nearest centreline point of the whole lap.
func nearest_anywhere(position: Vector2) -> int:
	var rough: int = _nearest_among(position, 0, count - 1, 8)
	return _nearest_among(position, rough - 8, rough + 8, 1)


## The road's height at a point, given its nearest centreline point; the edge's height beyond it.
func road_height(position: Vector2, index: int) -> float:
	var away: Vector2 = position - points[index]
	var along: float = away.dot(forwards[index])
	var next: int = (index + (1 if along >= 0.0 else count - 1)) % count
	var share: float = minf(1.0, absf(along) / spacing)
	var side: float = clampf(
			away.dot(rights[index]), -definition.half_width, definition.half_width
	)
	return lerpf(heights[index], heights[next], share) + side * banks[index]


## Whether the road is on a bridge at a centreline point.
func is_bridge(index: int) -> bool:
	return not decks.is_empty() and decks[index] == 1


## The name of the corner or straight at a centreline point.
func section_title(index: int) -> String:
	for section: TrackSection in sections:
		if section.contains(index):
			return section.title
	return ""


## A layout point (x east, y north, unscaled) as a position on the map.
func from_layout(point: Vector2) -> Vector2:
	var scale: float = definition.shape.get("scale", 1.0)
	return Vector2(point.x, -point.y) * scale + offset


## A position on the map as a layout point.
func to_layout(position: Vector2) -> Vector2:
	var scale: float = definition.shape.get("scale", 1.0)
	var point: Vector2 = (position - offset) / scale
	return Vector2(point.x, -point.y)


## Move the circuit so that its middle is the map's origin.
func _centre(raw: PackedVector2Array) -> PackedVector2Array:
	var bounds := Rect2(raw[0], Vector2.ZERO)
	for point: Vector2 in raw:
		bounds = bounds.expand(point)
	offset = -bounds.get_center()
	return Transform2D(0.0, offset) * raw


## Work out the direction of travel at every point.
func _measure_headings() -> void:
	for index: int in count:
		var step: Vector2 = (
				points[(index + 1) % count] - points[(index - 1 + count) % count]
		)
		var heading: float = atan2(step.x, -step.y)
		headings.append(heading)
		forwards.append(MathUtils.forward(heading))
		rights.append(MathUtils.right(heading))


## Work out how sharply the track bends at every point (1/m, positive to the right).
func _measure_curvatures() -> void:
	for index: int in count:
		var ahead: float = headings[(index + CURVE_REACH) % count]
		var behind: float = headings[(index - CURVE_REACH + count) % count]
		curvatures.append(
				MathUtils.wrap_angle(ahead - behind) / (2 * CURVE_REACH * spacing)
		)


## The nearest of a run of centreline points.
func _nearest_among(position: Vector2, first: int, last: int, step: int) -> int:
	var best: int = posmod(first, count)
	var best_apart: float = INF
	for number: int in range(first, last + 1, step):
		var index: int = posmod(number, count)
		var apart: float = position.distance_squared_to(points[index])
		if apart < best_apart:
			best_apart = apart
			best = index
	return best
