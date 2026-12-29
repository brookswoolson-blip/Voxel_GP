class_name MathUtils
extends RefCounted
## Small numeric helpers shared by the track, driving and drawing code.


## An angle brought into the range -PI..PI.
static func wrap_angle(angle: float) -> float:
	return wrapf(angle, -PI, PI)


## Smooth 0..1 ramp of a value that is already 0..1.
static func ease_in_out(share: float) -> float:
	return share * share * (3.0 - 2.0 * share)


## A repeatable pseudo-random value from 0 to 1 for a pair of whole numbers.
static func hash_cell(x: int, y: int) -> float:
	var mixed: int = (x * 374761393 + y * 668265263) & 0xffffffff
	mixed = ((mixed ^ (mixed >> 13)) * 1274126177) & 0xffffffff
	return float((mixed ^ (mixed >> 16)) & 0xffffffff) / 4294967296.0


## The average of each value of a closed loop with its neighbours, up to reach steps either way.
static func smooth_loop(values: PackedFloat32Array, reach: int) -> PackedFloat32Array:
	var count: int = values.size()
	var smoothed := PackedFloat32Array()
	smoothed.resize(count)
	var total: float = 0.0
	for step: int in range(-reach, reach + 1):
		total += values[posmod(step, count)]
	for index: int in count:
		smoothed[index] = total / (2 * reach + 1)
		total += (
				values[(index + reach + 1) % count] - values[posmod(index - reach, count)]
		)
	return smoothed


## Steps from one index of a closed loop to another, the short way round.
static func loop_steps(from: int, to: int, count: int) -> int:
	var steps: int = to - from
	if steps > count / 2:
		return steps - count
	if steps < -count / 2:
		return steps + count
	return steps


## The unit vector a car with this heading points along (0 is north, clockwise).
static func forward(heading: float) -> Vector2:
	return Vector2(sin(heading), -cos(heading))


## The unit vector to the right of a car with this heading.
static func right(heading: float) -> Vector2:
	return Vector2(cos(heading), sin(heading))


## A point on the map (x east, y south) and a height as a position in the 3D world.
static func to_world(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x, height, point.y)
