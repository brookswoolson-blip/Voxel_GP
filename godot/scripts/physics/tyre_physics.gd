class_name TyrePhysics
extends RefCounted
## Simcade and Simulation handling: a car on two axles with a tyre model, stepped four times per
## tick. The angle a tyre slips at gives its cornering force, which peaks and then falls away.
## Braking, power and cornering share each tyre's grip, and weight moves between the axles.

const SUBSTEPS = 4
const GRAVITY = 9.81
## Height of the centre of gravity in metres.
const GRAVITY_HEIGHT = 0.5
const REVERSE_SPEED = 9.0
## What a locked or spinning axle keeps of its grip along the car, and of its cornering force.
const SLIDING_DRIVE = 0.88
const SLIDING_CORNERING = 0.35

var _handling: HandlingModel
var _stiffness: float

# The car being stepped, and what is known about it for this step.
var _car: CarState
var _input: DriverInput
var _is_cpu: bool
var _slope: float
var _bank: float
var _mass: float
var _to_front: float
var _to_rear: float
var _step: float

# Its motion: along, sideways and turning.
var _along: float
var _sideways: float
var _turning: float
var _slip: float

# Grip coefficient of the tyres now, and the rear axle's share of the weight.
var _friction: float
var _rear_load: float

# Per axle: x front, y rear.
var _grip: Vector2 = Vector2.ZERO
var _slip_angle: Vector2 = Vector2.ZERO
var _drive: Vector2 = Vector2.ZERO
var _brake: Vector2 = Vector2.ZERO
var _corner: Vector2 = Vector2.ZERO
var _kept: Vector2 = Vector2.ONE


## Grip left in a tyre that is sliding well past its limit.
static func slide_grip(angle: float) -> float:
	return 1.0 - 0.35 * clampf((absf(angle) - 0.2) / 0.4, 0.0, 1.0)


## Works out the tyre curve from the handling settings.
func _init(handling: HandlingModel) -> void:
	_handling = handling
	_stiffness = tan(PI / (2.0 * handling.slide_shape)) / 0.10


## Move a car's speeds and heading on by one tick. slope is the climb ahead, bank the rise to the
## car's right. CPU drivers get ABS and traction control, as a good driver's feet would.
func step(
		car: CarState,
		input: DriverInput,
		is_cpu: bool,
		slope: float,
		bank: float,
		delta: float
) -> void:
	_car = car
	_input = input
	_is_cpu = is_cpu
	_slope = slope
	_bank = bank
	_step = delta / SUBSTEPS
	_to_front = car.spec.wheelbase * (1.0 - car.spec.front_weight)
	_to_rear = car.spec.wheelbase * car.spec.front_weight
	_along = car.speed
	_sideways = car.side_speed
	_turning = car.yaw_rate
	_slip = 0.0
	for _substep: int in SUBSTEPS:
		_advance()
	_store()


## One substep.
func _advance() -> void:
	_mass = _car.mass()
	var slide: float = atan2(_sideways, absf(_along)) if absf(_along) > 3.0 else 0.0
	var wheel: float = _wheel_angle(slide)
	_load_axles()
	_measure_slip_angles(wheel)
	_corner_forces()
	var force: float = _pedal_forces()
	_assist(force)
	_share_grip()
	_move(wheel, force)
	_follow_wheels(wheel, slide)


## The angle of the front wheels: the driver's, plus the steering's own pull into a slide, which
## makes a mild slide easy to catch and fades once the slide is big.
func _wheel_angle(slide: float) -> float:
	var lock: float = 0.6 / (1.0 + absf(_along) / 10.0)
	if not _is_cpu:
		var fast: float = clampf((absf(_along) - 10.0) / 25.0, 0.0, 1.0)
		lock *= 1.0 - _handling.speed_steer_cut * fast
	var pull: float = (
			_handling.self_steer * clampf(1.0 - (absf(slide) - 0.2) / 0.25, 0.0, 1.0)
	)
	if _handling.self_steer_from > 0.0:
		pull *= clampf((absf(slide) - _handling.self_steer_from) / 0.07, 0.0, 1.0)
	var front_slide: float = atan2(
			_sideways + _to_front * _turning, maxf(absf(_along), 0.5)
	)
	if _car.steer * front_slide > 0.0:
		lock += (1.0 - pull) * absf(front_slide)
	return clampf(_car.steer * lock + pull * slide, -0.6, 0.6)


## The grip of each axle from the weight on it, which moves with braking and power.
func _load_axles() -> void:
	var share: float = _car.spec.front_weight
	var weight: float = _mass * GRAVITY
	var moved: float = _mass * _car.acceleration * GRAVITY_HEIGHT / _car.spec.wheelbase
	moved *= _handling.weight_transfer
	var pressed: float = 1.0 + absf(_along * _turning) * absf(_bank) / GRAVITY
	var grip: float = (
			_car.lateral_grip * _handling.grip * Resistance.grip_on(_car.surface)
	)
	grip *= (1.0 - 0.15 * _car.tyre_wear) * _car.wet_grip * Slipstream.grip(_car)
	var front: float = maxf(0.2 * weight, weight * share * pressed - moved)
	var rear: float = maxf(0.2 * weight, weight * (1.0 - share) * pressed + moved)
	_friction = grip
	_rear_load = rear / (front + rear)
	# Road cars are set up to understeer: the rear tyres grip more.
	_grip = Vector2(front, rear * 1.1) * grip


## The angle between where each axle's tyres point and where they go.
func _measure_slip_angles(wheel: float) -> void:
	var pace: float = maxf(absf(_along), 3.0)
	_slip_angle.x = wheel - atan2(_sideways + _to_front * _turning, pace)
	_slip_angle.y = -atan2(_sideways - _to_rear * _turning, pace)


## The cornering force each axle would give without braking or power.
func _corner_forces() -> void:
	var rolling: float = clampf(absf(_along) / 3.0, 0.0, 1.0)
	var front: float = _handling.slide_shape * atan(_stiffness * _slip_angle.x)
	var rear: float = _handling.slide_shape * atan(_stiffness * 1.15 * _slip_angle.y)
	_corner.x = _grip.x * sin(front) * slide_grip(_slip_angle.x) * rolling
	_corner.y = _grip.y * sin(rear) * slide_grip(_slip_angle.y) * rolling


## Drive and brake forces from the pedals; returns the drive force. The rear gets less of the
## brakes as weight moves forward. Stopped, the player's brake pedal reverses.
func _pedal_forces() -> float:
	var brake: float = _input.brake
	_brake = Vector2.ZERO
	var force: float = 0.0
	if _is_reversing():
		force = -4.0 * _mass * brake
	else:
		force = Drivetrain.drive_force(_car, maxf(_along, 0.0), _input.throttle)
		if _along < -0.5:
			force = 15.0 * _mass * _input.throttle
		var total: float = (
				brake * 1.35 * _handling.brake_grip * _friction * _mass * GRAVITY
		)
		total *= 1.0 if _along >= 0.0 else -1.0
		_brake.y = total * 0.88 * _rear_load
		_brake.x = total - _brake.y
	var front_share: float = _car.spec.front_drive
	_drive.x = force * front_share - _brake.x
	_drive.y = force * (1.0 - front_share) - _brake.y
	return force


## Whether the brake pedal is backing the player's car up.
func _is_reversing() -> bool:
	if _is_cpu or _input.is_held or _input.throttle > 0.0:
		return false
	return _along < 0.3 and _input.brake > 0.0


## ABS and traction control hold each axle just inside the grip that cornering leaves it.
func _assist(force: float) -> void:
	var has_abs: bool = _is_cpu or _handling.abs_always or _car.spec.has_abs
	var room := Vector2(
			_spare_grip(_grip.x, _corner.x), _spare_grip(_grip.y, _corner.y)
	)
	if has_abs and _input.brake > 0.0:
		if _brake.x > 0.0:
			_drive.x = maxf(_drive.x, -room.x)
		if _brake.y > 0.0:
			_drive.y = maxf(_drive.y, -room.y)
	if force > 0.0 and (_is_cpu or _handling.traction_control):
		_drive = _drive.min(room)


## What an axle can still brake or push with while it corners.
func _spare_grip(grip: float, cornering: float) -> float:
	var left: float = sqrt(maxf(0.0, grip * grip - cornering * cornering))
	return _handling.brake_grip * maxf(0.3 * grip, left) * 0.92


## Split each axle's grip between driving and cornering, and note how hard the tyres slide.
func _share_grip() -> void:
	var most: Vector2 = _grip * _handling.brake_grip
	_kept = Vector2(_split_axle(_drive.x, most.x), _split_axle(_drive.y, most.y))
	if absf(_drive.x) > most.x:
		_drive.x = signf(_drive.x) * most.x * SLIDING_DRIVE
	if absf(_drive.y) > most.y:
		_drive.y = signf(_drive.y) * most.y * SLIDING_DRIVE
	_corner *= _kept
	_slip = maxf(_slip, clampf((absf(_slip_angle.x) - 0.075) / 0.09, 0.0, 1.0))
	_slip = maxf(_slip, clampf((absf(_slip_angle.y) - 0.075) / 0.09, 0.0, 1.0))


## The share of its cornering force an axle keeps under a drive or brake force. An axle asked for
## more than its grip locks or spins, and keeps little.
func _split_axle(force: float, most: float) -> float:
	var used: float = absf(force) / most
	if used > 1.0:
		_slip = 1.0
		return SLIDING_CORNERING
	_slip = maxf(_slip, (used - 0.92) * 8.0)
	return sqrt(1.0 - used * used)


## Everything that holds the car back, in newtons.
func _resistance() -> float:
	var direction: float = signf(_along)
	var slowing: float = Resistance.ROLLING * GRAVITY + Slipstream.drag(_car)
	slowing += Resistance.soft_ground(_car.surface, _along)
	if _input.throttle <= 0.0:
		slowing += Resistance.engine_braking(_car, _along)
	var air: float = Resistance.air(_car, _along) * (1.0 - 0.38 * _car.tow)
	return air + _mass * (direction * slowing + GRAVITY * _slope)


## Apply the forces to the car's motion.
func _move(wheel: float, force: float) -> void:
	var turned := Vector2(cos(wheel), sin(wheel))
	var front_push: float = _drive.x * turned.x - _corner.x * turned.y
	var front_side: float = _corner.x * turned.x + _drive.x * turned.y
	var pushed: float = (front_push + _drive.y - _resistance()) / _mass
	var sideways: float = (front_side + _corner.y) / _mass
	var inertia: float = _mass * _to_front * _to_rear * 1.15
	var before: float = _along
	var crossing := Vector2(_sideways, -_along) * _turning
	_along += (pushed + crossing.x) * _step
	_sideways += (sideways + crossing.y - GRAVITY * _bank) * _step
	_turning += (_to_front * front_side - _to_rear * _corner.y) / inertia * _step
	_stop_at_standstill(before, force)
	_car.acceleration += (
			(clampf(pushed, -15.0, 15.0) - _car.acceleration) * _step * 12.0
	)
	_wear_tyres()
	var pull: float = _drive.x + _drive.y + _brake.x + _brake.y
	Drivetrain.burn(_car, maxf(0.0, pull), maxf(_along, 0.0), _step)


## A car that rolls to a stop stays stopped rather than rolling back.
func _stop_at_standstill(before: float, force: float) -> void:
	var is_backing: bool = _input.brake > 0.0 and before < 0.3
	var has_turned: bool = before != 0.0 and signf(_along) != signf(before)
	if _input.throttle <= 0.0 and not is_backing and has_turned:
		_along = 0.0
	if _input.brake > 0.0 and before > 0.0 and _along < 0.0 and force >= 0.0:
		_along = 0.0


## Simulation: tyres lose grip the harder they work.
func _wear_tyres() -> void:
	if not _handling.tyre_wear:
		return
	var work: float = (
			absf(_corner.x * tan(_slip_angle.x)) + absf(_corner.y * tan(_slip_angle.y))
	)
	if _kept.x < 0.5 or _kept.y < 0.5:
		work += 0.3 * _mass * GRAVITY
	work *= maxf(absf(_along), 3.0) / (_mass * GRAVITY)
	_car.tyre_wear = minf(1.0, _car.tyre_wear + _step * work / 9000.0)


## At walking pace the car just follows its front wheels; with stability help it is also drawn
## back towards them out of a slide.
func _follow_wheels(wheel: float, slide: float) -> void:
	var share: float = clampf((absf(_along) - 1.5) / 2.0, 0.0, 1.0)
	var rolling: float = _along * tan(wheel) / _car.spec.wheelbase
	_turning = lerpf(rolling, _turning, share)
	_sideways *= share + (1.0 - share) * (1.0 - _step * 10.0)
	if _handling.stability_help and absf(_slip_angle.y) > 0.08:
		var help: float = clampf(1.0 - (absf(slide) - 0.3) / 0.25, 0.0, 1.0)
		_turning += (rolling - _turning) * minf(1.0, _step * 3.0) * help
	_car.heading += _turning * _step


## Hand the results back to the car.
func _store() -> void:
	var limit: float = Drivetrain.speed_limit(_car)
	_car.speed = clampf(_along, -REVERSE_SPEED, limit)
	_car.side_speed = clampf(_sideways, -40.0, 40.0)
	_car.yaw_rate = clampf(_turning, -6.0, 6.0)
	if _input.is_held:
		_car.speed = 0.0
		_car.side_speed = 0.0
		_car.yaw_rate = 0.0
	var is_moving: bool = absf(_car.speed) >= 1.0 or absf(_car.side_speed) >= 1.0
	_car.slip = minf(1.0, _slip) if is_moving else 0.0
