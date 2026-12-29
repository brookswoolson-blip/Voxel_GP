class_name BridgeLayer
extends RefCounted
## Carries a centreline over rivers: between a bridge's two ends the road runs straight from one
## bank's height to the other's instead of down into the water.


## Lay all bridges of a layout, each given by its ends in the direction of travel.
static func lay(line: Centreline, bridges: Array, scale: float) -> void:
	line.decks.resize(line.points.size())
	for bridge: Dictionary in bridges:
		var first: int = _nearest(line.points, _to_point(bridge["from"], scale))
		var last: int = _nearest(line.points, _to_point(bridge["to"], scale))
		_span(line, first, last)


## A layout place (x east, y north) as a centreline point (y south).
static func _to_point(place: Array, scale: float) -> Vector2:
	return Vector2(place[0], -place[1]) * scale


## The centreline point nearest to a place.
static func _nearest(points: PackedVector2Array, place: Vector2) -> int:
	var best: int = 0
	for index: int in points.size():
		if (
				place.distance_squared_to(points[index])
				< place.distance_squared_to(points[best])
		):
			best = index
	return best


## Level the road between two centreline points and mark it as a deck.
static func _span(line: Centreline, first: int, last: int) -> void:
	var count: int = line.points.size()
	var steps: int = posmod(last - first, count)
	var from: float = line.heights[first]
	var to: float = line.heights[last]
	for step: int in steps + 1:
		var index: int = (first + step) % count
		line.heights[index] = lerpf(from, to, float(step) / maxi(1, steps))
		line.decks[index] = 1
