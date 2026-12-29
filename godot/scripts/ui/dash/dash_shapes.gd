class_name DashShapes
extends RefCounted
## Outlines for drawing a dashboard: curves, ellipses and arcs as lists of points.

const CURVE_POINTS = 24
const ROUND_POINTS = 40


## A curve that leaves one point and reaches another, pulled towards a third.
static func curve(from: Vector2, pull: Vector2, to: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for number: int in CURVE_POINTS + 1:
		var share: float = float(number) / CURVE_POINTS
		points.append(from.lerp(pull, share).lerp(pull.lerp(to, share), share))
	return points


## Part of an ellipse, from one angle to another.
static func ellipse(
		middle: Vector2, radii: Vector2, from: float = 0.0, to: float = TAU
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for number: int in ROUND_POINTS + 1:
		var angle: float = lerpf(from, to, float(number) / ROUND_POINTS)
		points.append(middle + Vector2(cos(angle), sin(angle)) * radii)
	if is_equal_approx(to - from, TAU):
		points.remove_at(ROUND_POINTS)
	return points


## A stored colour, made darker or lighter.
static func shade(channels: Array, share: float = 1.0) -> Color:
	var colour: Color = JsonFile.to_colour(channels) * share
	return Color(minf(colour.r, 1.0), minf(colour.g, 1.0), minf(colour.b, 1.0))
