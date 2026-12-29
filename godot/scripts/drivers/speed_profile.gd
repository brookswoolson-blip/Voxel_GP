class_name SpeedProfile
extends RefCounted
## How fast an average car can go at every point of a lap: corner limits, then braking distances
## worked back up the track. CPU drivers scale it by their own grip and skill.

const GRAVITY = 9.81
const TOP_SPEED = 120.0
## Skidpad grip of the average car, in g.
const AVERAGE_GRIP = 0.88
const ARCADE_CORNERING = 31.0
const ARCADE_BRAKING = 12.5


## The speed profile of a line under a handling model.
static func build(
		path: TrackPath, line: PackedFloat32Array, handling: HandlingModel
) -> PackedFloat32Array:
	var bends: PackedFloat32Array = _line_bends(path, line, handling)
	var grip: float = ARCADE_CORNERING * handling.grip
	if handling.is_tyre_model:
		grip = (
				AVERAGE_GRIP
				* GRAVITY
				* handling.grip
				* (0.93 if handling.tyre_wear else 0.95)
		)
	var speeds := PackedFloat32Array()
	for index: int in path.count:
		var available: float = grip + 9.8 * path.banks[index]
		speeds.append(_corner_speed(bends[index], available, handling.is_tyre_model))
	_add_braking(speeds, bends, path.spacing, grip, handling)
	return speeds


## How sharply a line bends at every point (1/m), averaged over about 12 m either way.
static func measure_bends(
		path: TrackPath, line: PackedFloat32Array
) -> PackedFloat32Array:
	var count: int = path.count
	var reach: int = maxi(2, roundi(12.0 / path.spacing))
	var bends := PackedFloat32Array()
	for index: int in count:
		var before: int = (index - reach + count) % count
		var after: int = (index + reach) % count
		var here: Vector2 = path.point_beside(index, line[index])
		var arriving: Vector2 = here - path.point_beside(before, line[before])
		var leaving: Vector2 = path.point_beside(after, line[after]) - here
		var travelled: float = maxf((arriving.length() + leaving.length()) / 2.0, 0.1)
		bends.append(absf(arriving.angle_to(leaving)) / travelled)
	return MathUtils.smooth_loop(bends, reach)


## The bends that limit speed. Arcade counts the centreline's own; the tyre models follow the
## line, but never count less than half of the centreline's.
static func _line_bends(
		path: TrackPath, line: PackedFloat32Array, handling: HandlingModel
) -> PackedFloat32Array:
	var bends := PackedFloat32Array()
	if not handling.is_tyre_model:
		for bend: float in path.curvatures:
			bends.append(absf(bend))
		return bends
	bends = measure_bends(path, line)
	for index: int in path.count:
		bends[index] = maxf(bends[index], absf(path.curvatures[index]) * 0.5)
	return bends


## The most speed a bend allows with a given sideways grip (m/s²).
static func _corner_speed(bend: float, grip: float, is_tyre_model: bool) -> float:
	if bend < 0.0001:
		return TOP_SPEED
	if is_tyre_model:
		return minf(TOP_SPEED, sqrt(grip / bend))
	return minf(TOP_SPEED, (0.12 + sqrt(0.0144 + 4.0 * bend * grip)) / (2.0 * bend))


## Lower each speed to one from which a car can still slow down for what follows.
static func _add_braking(
		speeds: PackedFloat32Array,
		bends: PackedFloat32Array,
		spacing: float,
		grip: float,
		handling: HandlingModel
) -> void:
	var count: int = speeds.size()
	var braking: float = ARCADE_BRAKING * handling.grip
	if handling.is_tyre_model:
		braking = AVERAGE_GRIP * GRAVITY * handling.grip * handling.brake_grip
		braking *= 0.96 if handling.tyre_wear else 0.95
	for _lap: int in 2:
		for index: int in range(count - 1, -1, -1):
			var next: float = speeds[(index + 1) % count]
			var slowing: float = braking
			if handling.is_tyre_model:
				var used: float = next * next * bends[index] / grip
				slowing *= sqrt(maxf(0.2, 1.0 - used * used))
			speeds[index] = minf(
					speeds[index], sqrt(next * next + 2.0 * slowing * spacing)
			)
