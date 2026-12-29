class_name CarCollisions
extends RefCounted
## Cars touching each other: each car is two circles, one near each end. Touching cars are pushed
## apart, share speed when one runs into the back of another, and get dented by hard hits.

const NEAR_SQUARED = 64.0
## A new touch of the same two cars counts as another hit after this many seconds.
const HIT_PAUSE = 0.5
const ENDS: Array[float] = [-1.0, 1.0]

var _walls: WallContact
var _events: RaceEvents
var _clock: float = 0.0
var _last_touch: Dictionary[int, float] = {}


## Needs the walls, so cars aren't pushed into them, and somewhere to report hits.
func _init(walls: WallContact, events: RaceEvents) -> void:
	_walls = walls
	_events = events


## Handle every pair of cars for this tick.
func update(cars: Array[CarState], delta: float) -> void:
	_clock += delta
	for first: int in cars.size():
		for second: int in range(first + 1, cars.size()):
			var a: CarState = cars[first]
			var b: CarState = cars[second]
			if a.position.distance_squared_to(b.position) > NEAR_SQUARED:
				continue
			if _touch_pair(a, b, first * 64 + second):
				_drag(a)
				_drag(b)


## Test both ends of both cars; true if any touched.
func _touch_pair(a: CarState, b: CarState, pair: int) -> bool:
	var has_touched: bool = false
	for end_a: float in ENDS:
		for end_b: float in ENDS:
			var from: Vector2 = _end_of(a, end_a)
			var to: Vector2 = _end_of(b, end_b)
			var apart: float = from.distance_to(to)
			var reach: float = a.spec.contact_radius + b.spec.contact_radius
			if apart >= reach or apart <= 0.001:
				continue
			has_touched = true
			var normal: Vector2 = (to - from) / apart
			_first_touch(a, b, from + normal * a.spec.contact_radius, normal, pair)
			_push_apart(a, b, normal * (reach - apart) / 2.0)
			_share_speed(a, b, (from + to) / 2.0)
			_rub(a, b, (from + to) / 2.0, (reach - apart) / 2.0)
	return has_touched


## The middle of the circle at one end of a car.
func _end_of(car: CarState, end: float) -> Vector2:
	return (
			car.position
			+ car.forward() * (car.spec.length / 2.0 - car.spec.contact_radius) * end
	)


## Dent both cars where they met, with a sound that matches the damage.
func _first_touch(
		a: CarState, b: CarState, touch: Vector2, normal: Vector2, pair: int
) -> void:
	var last: float = _last_touch.get(pair, -INF)
	_last_touch[pair] = _clock
	if _clock - last <= HIT_PAUSE:
		return
	var closing: float = maxf(0.0, (a.velocity() - b.velocity()).dot(normal)) * 3.6
	var level_a: CrashDamage.Level = CrashDamage.add_dent(a, touch, closing)
	var level_b: CrashDamage.Level = CrashDamage.add_dent(b, touch, closing)
	if level_a != CrashDamage.Level.NONE:
		_events.report_dent(a)
		_events.report_dent(b)
	if closing > 2.0:
		_crash_sound(maxi(level_a, level_b), touch, closing)
		var is_major: bool = maxi(level_a, level_b) == CrashDamage.Level.MAJOR
		_pause_sounds(a, b, 0.5 if is_major else 0.3)


## A bump, a crash or a big crash, louder the harder the hit.
func _crash_sound(level: int, touch: Vector2, closing: float) -> void:
	match level:
		CrashDamage.Level.MAJOR:
			_events.make_sound(
					&"car_major", touch, minf(0.8, 0.6 + (closing - 16.0) / 40.0)
			)
		CrashDamage.Level.MINOR:
			_events.make_sound(
					&"car_minor", touch, minf(0.9, 0.55 + (closing - 8.0) / 30.0)
			)
		_:
			_events.make_sound(&"car_tap", touch, minf(0.7, 0.25 + closing / 16.0))


## Move both cars apart by half their overlap, or one by all of it if a wall holds the other.
func _push_apart(a: CarState, b: CarState, push: Vector2) -> void:
	var can_a: bool = not a.is_parked and _is_free(a, a.position - push)
	var can_b: bool = not b.is_parked and _is_free(b, b.position + push)
	if can_a and can_b:
		a.position -= push
		b.position += push
	elif can_a and _is_free(a, a.position - push * 2.0):
		a.position -= push * 2.0
	elif can_b and _is_free(b, b.position + push * 2.0):
		b.position += push * 2.0


## Whether a car fits at a position.
func _is_free(car: CarState, position: Vector2) -> bool:
	return _walls.find_touch(car, position) == WallContact.NOWHERE


## Nose to tail, the two cars meet at the speed in between.
func _share_speed(a: CarState, b: CarState, touch: Vector2) -> void:
	var ahead: float = (b.position - a.position).dot(a.forward())
	if absf(ahead) <= a.spec.length * 0.55:
		return
	var rear: CarState = a if ahead > 0.0 else b
	var front: CarState = b if ahead > 0.0 else a
	if rear.speed <= front.speed:
		return
	var difference: float = rear.speed - front.speed
	var shared: float = (rear.speed + front.speed) / 2.0
	rear.speed = shared - 0.3
	front.speed = minf(Drivetrain.speed_limit(front), shared + 0.3)
	if difference > 1.5 and a.sound_pause <= 0.0:
		_events.make_sound(&"car_tap", touch, minf(1.0, 0.3 + difference / 14.0))
		_pause_sounds(a, b, 0.3)


## The sound of rubbing side by side.
func _rub(a: CarState, b: CarState, touch: Vector2, overlap: float) -> void:
	if a.sound_pause > 0.0 or b.sound_pause > 0.0:
		return
	if maxf(absf(a.speed), absf(b.speed)) <= 4.0:
		return
	var kind: StringName = &"car_tap" if overlap > 0.12 else &"car_scrape"
	var volume: float = 0.35 + absf(a.speed - b.speed) / 10.0 + overlap
	_events.make_sound(kind, touch, minf(0.8, volume))
	_pause_sounds(a, b, randf_range(0.22, 0.32))


## Keep two cars quiet for a moment.
func _pause_sounds(a: CarState, b: CarState, seconds: float) -> void:
	a.sound_pause = seconds
	b.sound_pause = seconds


## Touching costs a little speed and most of a slide.
func _drag(car: CarState) -> void:
	car.speed *= 0.998
	car.side_speed *= 0.8
	car.yaw_rate *= 0.8
