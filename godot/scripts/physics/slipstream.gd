class_name Slipstream
extends RefCounted
## The air around cars that run close together. A car in another's wake is towed along but has a
## little less grip; it also takes some drag off the car in front. A nose beside a rival's rear
## quarter gets a small pull and holds the rival back. All of it grows with speed squared.

const WAKE_LENGTH = 70.0
const FULL_SPEED = 55.0
## How fast the air builds and fades, per second.
const RESPONSE = 3.0


## Extra pull from the air, in m/s².
static func pull(car: CarState) -> float:
	return 2.2 * car.tow + 0.5 * car.pushed + 0.8 * car.side_pull


## Extra drag from a rival alongside, in m/s².
static func drag(car: CarState) -> float:
	return 1.6 * car.side_drag


## Share of the grip left in a rival's turbulent wake.
static func grip(car: CarState) -> float:
	return 1.0 - 0.06 * car.tow


## Update every car's air for this tick.
static func update(cars: Array[CarState], path: TrackPath, delta: float) -> void:
	# Per car: x tow, y push, z side pull, w side drag.
	var effects: Array[Vector4] = []
	effects.resize(cars.size())
	for follower: int in cars.size():
		if cars[follower].is_out():
			continue
		var side: float = path.side_of(cars[follower].position, cars[follower].index)
		for other: int in cars.size():
			if other != follower and not cars[other].is_out():
				_add_pair(effects, cars, path, follower, other, side)
	var share: float = minf(1.0, delta * RESPONSE)
	for number: int in cars.size():
		_settle(cars[number], effects[number], share)


## Add what one car does to the air of another.
static func _add_pair(
		effects: Array[Vector4],
		cars: Array[CarState],
		path: TrackPath,
		follower: int,
		other: int,
		side: float
) -> void:
	var car: CarState = cars[follower]
	var rival: CarState = cars[other]
	var ahead: float = (
			MathUtils.loop_steps(car.index, rival.index, path.count) * path.spacing
	)
	if ahead >= WAKE_LENGTH or ahead < -0.1 * rival.spec.length:
		return
	var apart: float = absf(path.side_of(rival.position, car.index) - side)
	if ahead > 0.0:
		var gap: float = maxf(0.0, ahead - (car.spec.length + rival.spec.length) / 2.0)
		var tow: float = _wake(gap, ahead, apart)
		effects[follower].x = 1.0 - (1.0 - effects[follower].x) * (1.0 - tow)
		var push: float = exp(-gap / 3.0) * exp(-((apart / 1.1) ** 2))
		effects[other].y = maxf(effects[other].y, push)
	if ahead < rival.spec.length * 1.1 and apart > 1.5 and apart < 4.0:
		var length: float = rival.spec.length
		var along: float = exp(-(((-ahead + 0.5 * length) / (0.35 * length)) ** 2))
		var beside: float = along * exp(-(((apart - 2.1) / 0.8) ** 2))
		effects[follower].z = maxf(effects[follower].z, beside)
		effects[other].w = maxf(effects[other].w, beside)


## Strength of the wake at a gap behind a car and a distance to its side.
static func _wake(gap: float, ahead: float, apart: float) -> float:
	var width: float = 1.0 + gap * 0.03
	var fade: float = clampf((WAKE_LENGTH - ahead) / 15.0, 0.0, 1.0)
	return fade * exp(-((apart / width) ** 2)) / (1.0 + (gap / 9.0) ** 2)


## Ease a car's air towards its new values, so that nothing switches abruptly.
static func _settle(car: CarState, target: Vector4, share: float) -> void:
	var strength: float = clampf(car.speed / FULL_SPEED, 0.0, 1.0) ** 2
	car.tow = lerpf(car.tow, target.x * strength, share)
	car.pushed = lerpf(car.pushed, target.y * strength, share)
	car.side_pull = lerpf(car.side_pull, target.z * strength, share)
	car.side_drag = lerpf(car.side_drag, target.w * strength, share)
