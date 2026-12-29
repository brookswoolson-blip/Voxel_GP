class_name CpuDriver
extends RefCounted
## Drives a car round the racing line: brakes late, dives for gaps, leaves room, and finds its way
## back after going off.

## How far from the centreline a driver goes on a road course.
const ROAD_EDGE = 4.4
const WALL_MARGIN = 1.9
## Seconds between checks that a car is getting anywhere, and the points it must have covered.
const CHECK_PAUSE = 3.0
const LEAST_PROGRESS = 8.0
const MOST_TIME_OFF = 7.0

var _surface: TrackSurface
var _path: TrackPath
var _guide: DriverGuide


## Gives the driver the track and what there is to know about it.
func _init(surface: TrackSurface, guide: DriverGuide) -> void:
	_surface = surface
	_path = surface.path
	_guide = guide


## What this car's driver does this tick.
func drive(car: CarState, cars: Array[CarState], delta: float) -> DriverInput:
	var is_off: bool = car.surface >= TrackSurface.Kind.GRAVEL
	var traffic := TrafficView.new(car, _path, _edge_for(car), _braking_for(car))
	traffic.look_at_cars(cars)
	_recover(car, is_off, delta)
	var index: int = _aim_index(car, is_off)
	_choose_side(car, traffic, index, is_off, delta)
	var target: Vector2 = _path.point_beside(index, car.target_side)
	var away: Vector2 = target - car.position
	var turn: float = MathUtils.wrap_angle(atan2(away.x, -away.y) - car.heading)
	var speed: float = _target_speed(car, traffic, turn, is_off)
	var input: DriverInput = _use_pedals(car, speed)
	input.steer = clampf(turn * 2.8, -1.0, 1.0)
	if _guide.handling.is_tyre_model:
		input.is_analog = true
		if car.speed > 3.0:
			_steer_on_tyres(car, input, target)
	return input


## How far to the side this car may go.
func _edge_for(car: CarState) -> float:
	if _path.definition.is_street:
		return _path.definition.half_width - car.spec.half_width - WALL_MARGIN
	return ROAD_EDGE


## The braking a driver counts on when following another car, in m/s².
func _braking_for(car: CarState) -> float:
	return 6.0 * (1.0 if _guide.handling.is_tyre_model else 1.4) * car.wet_grip


## The centreline point the driver looks at, further ahead at speed.
func _aim_index(car: CarState, is_off: bool) -> int:
	var pace: float = absf(car.speed)
	var distance: float = (
			5.0 + pace * 0.32 if _path.definition.is_street else 9.0 + pace * 0.5
	)
	if is_off:
		distance = 6.0
	return (car.index + maxi(4, roundi(distance / _path.spacing))) % _path.count


## Move the driver's aim across the road, towards the line, a gap, or away from a rival.
func _choose_side(
		car: CarState, traffic: TrafficView, index: int, is_off: bool, delta: float
) -> void:
	var edge: float = _edge_for(car)
	var wanted: float = clampf(_guide.line[index] + car.line_bias, -edge, edge)
	if is_off or car.wall_time > 0.0:
		wanted = 0.0
	else:
		if traffic.yielding_side != TrafficView.NONE:
			wanted = traffic.yielding_side
		elif traffic.passing_side != TrafficView.NONE:
			wanted = traffic.passing_side
		wanted = traffic.keep_clear(wanted)
	car.target_side = move_toward(car.target_side, wanted, delta * 4.0)


## How fast to go here: the profile scaled by the car and driver, and whatever traffic allows.
func _target_speed(
		car: CarState, traffic: TrafficView, turn: float, is_off: bool
) -> float:
	var steps: int = 10
	if _guide.handling.is_tyre_model:
		steps += roundi(absf(car.speed) * 0.3 / _path.spacing)
	var keenness: float = car.driver_skill + (0.03 if traffic.is_chasing else 0.0)
	var speed: float = (
			_guide.slowest_ahead(car.index, steps) * keenness * car.corner_factor
	)
	speed = minf(speed, traffic.speed_limit)
	speed = minf(speed, minf(Drivetrain.speed_limit(car), car.redline_speed() * 0.99))
	if is_off:
		speed = minf(speed, 22.0)
	if absf(turn) > 0.6:
		speed = minf(speed, 14.0)
	return speed


## Put a car that is stuck, or lost in the grass, back on the line.
func _recover(car: CarState, is_off: bool, delta: float) -> void:
	var is_stuck: bool = false
	car.check_time += delta
	if car.check_time > CHECK_PAUSE:
		is_stuck = car.progress - car.check_progress < LEAST_PROGRESS
		car.check_progress = car.progress
		car.check_time = 0.0
	car.off_track_time = car.off_track_time + delta if is_off else 0.0
	if not is_stuck and car.off_track_time <= MOST_TIME_OFF:
		return
	var side: float = clampf(_guide.line[car.index] + car.line_bias, -2.5, 2.5)
	car.stand_at(
			_path.point_beside(car.index, side), _path.headings[car.index], car.index
	)
	car.height = _surface.height_at(car.position, car.index)
	car.target_side = _guide.line[car.index]


## The pedals for a target speed: above it, brakes in proportion; below it, the throttle that
## balances drag, ground and hill, plus more the further below it is.
func _use_pedals(car: CarState, target: float) -> DriverInput:
	var is_tyre_model: bool = _guide.handling.is_tyre_model
	var missing: float = target - car.speed
	if missing < -0.3:
		var brake: float = clampf(
				(-missing - 0.3) / 1.2, 0.0, 0.9 if is_tyre_model else 1.0
		)
		return DriverInput.new(0.0, brake)
	var needed: float = Resistance.ROLLING * Resistance.GRAVITY + Slipstream.drag(car)
	needed += absf(Resistance.air(car, car.speed)) / car.mass()
	needed += Resistance.soft_ground(car.surface, car.speed) + 9.8 * car.pitch
	var full: float = (
			Drivetrain.drive_force(car, maxf(car.speed, 0.0), 1.0) / car.mass()
	)
	if not is_tyre_model:
		full += Slipstream.pull(car)
	var balance: float = needed / full if full > 0.05 else 1.0
	return DriverInput.new(clampf(balance + missing * 0.8, 0.0, 1.0))


## On the tyre models: steer from the way the car is really travelling, onto an arc through the
## target, catching any rotation beyond it, and share the grip between corner and pedals.
func _steer_on_tyres(car: CarState, input: DriverInput, target: Vector2) -> void:
	var slide: float = atan2(car.side_speed, car.speed)
	var away: Vector2 = target - car.position
	var travel: float = car.heading + slide
	var side: float = away.dot(MathUtils.right(travel))
	var ahead: float = away.dot(MathUtils.forward(travel))
	var bend: float = 2.0 * side / maxf(1.0, ahead * ahead + side * side)
	var excess: float = car.yaw_rate - car.speed * bend
	var wheel: float = atan(bend * car.spec.wheelbase) + slide - 0.3 * excess
	input.steer = clampf(wheel / (0.6 / (1.0 + car.speed / 10.0)), -1.0, 1.0)
	_ease_pedals(car, input, slide)


## Use no more pedal than cornering leaves grip for, and gather up big slides.
func _ease_pedals(car: CarState, input: DriverInput, slide: float) -> void:
	var used: float = _grip_used(car)
	input.brake = minf(input.brake, 0.78 * sqrt(maxf(0.04, 1.0 - used * used)))
	if used > 0.95:
		input.throttle = minf(input.throttle, 0.6)
	var side: float = _path.side_of(car.position, car.index)
	if side * car.yaw_rate < 0.0 and absf(side) > _edge_for(car) + 0.5:
		# Running out of road on the outside: ease off so that the front tyres can turn the car.
		input.throttle = minf(input.throttle, 0.25)
	if absf(slide) > 0.3:
		input.throttle = 0.0
		input.brake = maxf(input.brake, 0.25)
	elif absf(slide) > 0.12:
		input.throttle *= 0.5


## The share of the cornering grip in use. Banking adds grip; power takes weight, and so grip, off
## the front tyres.
func _grip_used(car: CarState) -> float:
	var bank: float = absf(_path.banks[car.index])
	var grip: float = car.lateral_grip * _guide.handling.grip * car.wet_grip
	var spec: CarSpec = car.spec
	var lightened: float = maxf(0.0, car.acceleration) * TyrePhysics.GRAVITY_HEIGHT
	lightened /= spec.wheelbase * TyrePhysics.GRAVITY * spec.front_weight
	var front: float = maxf(0.5, 1.0 - lightened * _guide.handling.weight_transfer)
	var available: float = (grip + bank) / maxf(0.5, 1.0 - grip * bank) * front
	return absf(car.speed * car.yaw_rate) / (TyrePhysics.GRAVITY * available)
