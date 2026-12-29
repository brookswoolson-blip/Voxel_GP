class_name HeightProfile
extends RefCounted
## Turns a centreline's raw heights into a road a car can drive.

## The steepest real grade among the circuits (Laguna Seca's Corkscrew).
const STEEPEST = 0.18
## Only a track with grades past this has survey errors worth repairing.
const IMPOSSIBLE = 0.22
const ROUNDING = 15


## Smooth heights for a centreline.
static func build(line: Centreline) -> PackedFloat32Array:
	var heights: PackedFloat32Array = MathUtils.smooth_loop(
			line.heights, line.smoothing
	)
	var gaps: PackedFloat32Array = _gaps(line.points)
	if not _has_walls(heights, gaps):
		return heights
	heights = _limit_grades(heights, gaps)
	# The limiter leaves flat ramps with sharp ends: round them over about 30 metres.
	for _pass: int in 2:
		heights = MathUtils.smooth_loop(heights, ROUNDING)
	return heights


## Distance from each point to the next.
static func _gaps(points: PackedVector2Array) -> PackedFloat32Array:
	var gaps := PackedFloat32Array()
	for index: int in points.size():
		gaps.append(
				maxf(0.1, points[index].distance_to(points[(index + 1) % points.size()]))
		)
	return gaps


## Whether any grade is too steep to be real.
static func _has_walls(heights: PackedFloat32Array, gaps: PackedFloat32Array) -> bool:
	for index: int in heights.size():
		var rise: float = heights[(index + 1) % heights.size()] - heights[index]
		if absf(rise) > IMPOSSIBLE * gaps[index]:
			return true
	return false


## Ease every grade down to the steepest real one while keeping the lap's total climb.
static func _limit_grades(
		source: PackedFloat32Array, gaps: PackedFloat32Array
) -> PackedFloat32Array:
	var heights: PackedFloat32Array = source.duplicate()
	var lowest: float = _lowest(heights)
	var climb: float = _highest(heights) - lowest
	for _pass: int in 4:
		for _sweep: int in 4000:
			if not _ease_once(heights, gaps):
				break
		var low: float = _lowest(heights)
		var stretch: float = climb / maxf(_highest(heights) - low, 0.01)
		if stretch < 1.005:
			break
		for index: int in heights.size():
			heights[index] = lowest + (heights[index] - low) * stretch
	return heights


## Pull the ends of each steep step together a little; false once nothing had to move.
static func _ease_once(heights: PackedFloat32Array, gaps: PackedFloat32Array) -> bool:
	var moved: bool = false
	for index: int in heights.size():
		var next: int = (index + 1) % heights.size()
		var rise: float = heights[next] - heights[index]
		var most: float = STEEPEST * gaps[index]
		if absf(rise) > most + 0.00001:
			var share: float = (absf(rise) - most) / 2.0 * signf(rise)
			heights[index] += share
			heights[next] -= share
			moved = true
	return moved


## The lowest height of the lap.
static func _lowest(heights: PackedFloat32Array) -> float:
	var lowest: float = INF
	for height: float in heights:
		lowest = minf(lowest, height)
	return lowest


## The highest height of the lap.
static func _highest(heights: PackedFloat32Array) -> float:
	var highest: float = -INF
	for height: float in heights:
		highest = maxf(highest, height)
	return highest
