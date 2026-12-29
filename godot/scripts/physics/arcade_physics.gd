class_name ArcadePhysics
extends RefCounted
## Arcade handling: the wheel turns the car directly, as fast as the grip allows. Asking for more
## makes the tyres squeal and the car run a little wide. It can also spin, if the settings allow it.

const SPIN_TIME = 1.3
const REVERSE_SPEED = 9.0

var _grip: float
var _spin_chance: float


## Takes the grip and the chance of a spin from the handling settings.
func _init(handling: HandlingModel) -> void:
	_grip = handling.grip
	_spin_chance = handling.spin_chance


## Move a car's speed and heading on by one tick. slope is the climb ahead, bank the rise to the
## car's right, both in metres per metre.
func step(
		car: CarState, input: DriverInput, slope: float, bank: float, delta: float
) -> void:
	var surface_grip: float = Resistance.grip_on(car.surface)
	var force: float = 0.0
	if car.speed >= -0.05:
		force = Drivetrain.drive_force(car, maxf(car.speed, 0.0), input.throttle)
	var change: float = _pedals(car, input, force, surface_grip) - 9.8 * slope
	var next: float = _limit_change(car, input, car.speed + change * delta)
	Drivetrain.burn(car, force, maxf(car.speed, 0.0), delta)
	if car.spin_left > 0.0:
		next = _spin(car, next, delta)
	elif absf(next) > 0.1:
		var pull: float = force / car.mass() / (surface_grip * Resistance.GRAVITY)
		_turn(car, input, next, _turn_grip(car, surface_grip, bank), pull, delta)
	else:
		car.slip = 0.0
		car.side_speed = 0.0
	car.speed = maxf(next, -REVERSE_SPEED)
	if input.is_held:
		car.speed = 0.0
		car.side_speed = 0.0
		car.slip = 0.0


## Speeding up and slowing down from the pedals, the air and the ground, in m/s².
func _pedals(
		car: CarState, input: DriverInput, force: float, surface_grip: float
) -> float:
	var change: float = 0.0
	if car.speed >= -0.05:
		change = force / car.mass() + input.throttle * Slipstream.pull(car)
		if car.speed > 0.3:
			change -= input.brake * (14.0 * surface_grip + 2.0) * _car_grip(car)
		elif car.is_player:
			change -= input.brake * 4.0
	else:
		change = input.throttle * 15.0
		if car.speed > -REVERSE_SPEED:
			change -= input.brake * 4.0
	var slowing: float = Resistance.ROLLING * Resistance.GRAVITY + Slipstream.drag(car)
	slowing += absf(Resistance.air(car, car.speed)) / car.mass()
	slowing += Resistance.soft_ground(car.surface, car.speed)
	if input.throttle <= 0.0:
		slowing += Resistance.engine_braking(car, car.speed)
	return change - signf(car.speed) * slowing


## Stop a change of speed from carrying the car through a standstill or past its limit.
func _limit_change(car: CarState, input: DriverInput, next: float) -> float:
	var speed: float = car.speed
	if input.is_held:
		return 0.0
	var is_coasting: bool = input.throttle <= 0.0 and input.brake <= 0.0
	if is_coasting and speed != 0.0 and signf(next) != signf(speed):
		return 0.0
	if input.brake > 0.0 and speed > 0.0 and next < 0.0:
		return 0.0
	if input.throttle > 0.0 and speed < 0.0 and next > 0.0:
		return 0.0
	var limit: float = Drivetrain.speed_limit(car)
	return maxf(limit, speed - 0.001) if next > limit else next


## The car's grip now, compared with an average car in the dry.
func _car_grip(car: CarState) -> float:
	return car.dry_grip * car.wet_grip * _grip


## Sideways grip for turning, in m/s². Leaning into a banked turn adds some.
func _turn_grip(car: CarState, surface_grip: float, bank: float) -> float:
	var help: float = 9.8 * maxf(0.0, -signf(car.steer) * bank)
	return 34.0 * surface_grip * _car_grip(car) * Slipstream.grip(car) + help


## Turn the car, and let it slide when it is asked for more than the grip gives. pull is the
## drive force as a share of what the tyres could hold on this surface.
func _turn(
		car: CarState,
		input: DriverInput,
		next: float,
		grip: float,
		pull: float,
		delta: float
) -> void:
	var pace: float = absf(next)
	var wanted: float = 2.6 * minf(pace / 4.0, 1.0)
	var possible: float = grip / pace + 0.12
	car.heading += car.steer * minf(wanted, possible) * delta * signf(next)
	var over: float = maxf(0.0, absf(car.steer) * wanted / possible - 1.0)
	car.slip = _measure_slip(car, input, next, over, pull)
	var wide: float = -signf(car.steer) * minf(pace * 0.05, over * pace * 0.04)
	car.side_speed += (wide - car.side_speed) * minf(1.0, delta * 3.0)
	var is_upset: bool = input.brake > 0.5 or car.surface >= TrackSurface.Kind.GRAVEL
	if (
			over > 0.6
			and pace > 22.0
			and is_upset
			and randf() < delta * over * _spin_chance
	):
		car.spin_left = SPIN_TIME
		car.spin_side = 1.0 if car.steer >= 0.0 else -1.0
		car.spin_heading = car.heading


## How hard the tyres slide: from turning too hard, spinning the wheels, or locking them.
func _measure_slip(
		car: CarState, input: DriverInput, next: float, over: float, pull: float
) -> float:
	var slip: float = 0.0
	var pace: float = absf(next)
	if pace > 8.0:
		slip = clampf(over / 0.7, 0.0, 1.0) * clampf((pace - 8.0) / 10.0, 0.0, 1.0)
	var driven_weight: float = 1.0 - car.spec.front_weight
	if car.spec.front_drive >= 1.0:
		driven_weight = car.spec.front_weight
	elif car.spec.front_drive > 0.0:
		driven_weight = 1.0
	if (
			input.throttle > 0.7
			and next > 0.0
			and next < 9.0
			and pull > driven_weight * 1.05
	):
		slip = maxf(slip, 0.5)
	if input.brake > 0.8 and next > 15.0 and not car.spec.has_abs:
		slip = maxf(slip, 0.35)
	return slip


## One tick of a spin: rotate, slide on the way the car was going, and scrub off speed.
func _spin(car: CarState, next: float, delta: float) -> float:
	var rate: float = 4.0 * PI / SPIN_TIME * (car.spin_left / SPIN_TIME)
	car.heading += car.spin_side * rate * delta
	car.slip = 1.0
	car.spin_left -= delta
	car.side_speed *= 1.0 - delta * 3.0
	if car.spin_left <= 0.0:
		car.spin_left = 0.0
		car.heading = car.spin_heading
	return next * (1.0 - delta * 0.9)
