class_name CarMotion
extends RefCounted
## Moves one car on by one tick: steering, gearbox, the handling model, walls and the ground.

const STICK_RATE = 14.0
const KEY_RATE = 8.0
const KEY_RETURN_RATE = 10.0
const MOST_ROLL = 0.09

var _surface: TrackSurface
var _walls: WallContact
var _handling: HandlingModel
var _arcade: ArcadePhysics
var _tyres: TyrePhysics


## Chooses the model that goes with the way of handling.
func _init(surface: TrackSurface, walls: WallContact, handling: HandlingModel) -> void:
	_surface = surface
	_walls = walls
	_handling = handling
	if handling.is_tyre_model:
		_tyres = TyrePhysics.new(handling)
	else:
		_arcade = ArcadePhysics.new(handling)


## One tick for one car. is_cpu is also true when the computer drives the player's car.
func step(car: CarState, input: DriverInput, is_cpu: bool, delta: float) -> void:
	var path: TrackPath = _surface.path
	car.surface = _surface.kind_at(car.index, path.side_of(car.position, car.index))
	_turn_wheel(car, input, delta)
	var slope: float = _slope_ahead(car)
	var bank: float = _bank_under(car)
	Drivetrain.update(car, input.throttle, delta)
	if _handling.is_tyre_model:
		_tyres.step(car, input, is_cpu, slope, clampf(bank, -0.3, 0.3), delta)
	else:
		_arcade.step(car, input, slope, clampf(bank, -0.12, 0.12), delta)
	car.throttle = input.throttle
	car.is_braking = input.brake > 0.04 and (car.speed > 0.0 or input.is_held)
	car.travelled += car.speed * delta
	_travel(car, delta)
	_settle_body(car, slope, clampf(bank, -0.12, 0.12), delta)
	_track_progress(car)


## Turn the steering towards where the driver wants it.
func _turn_wheel(car: CarState, input: DriverInput, delta: float) -> void:
	var rate: float = KEY_RATE if input.steer != 0.0 else KEY_RETURN_RATE
	if input.is_analog:
		rate = STICK_RATE
	car.steer = move_toward(car.steer, input.steer, rate * delta)


## The climb along the car, over four metres.
func _slope_ahead(car: CarState) -> float:
	var ahead: Vector2 = car.forward() * 2.0
	var front: float = _surface.height_at(car.position + ahead, _beside(car, ahead))
	var back: float = _surface.height_at(car.position - ahead, _beside(car, -ahead))
	return (front - back) / 4.0


## The rise to the car's right: the track's own banking on it, the ground's off it.
func _bank_under(car: CarState) -> float:
	var path: TrackPath = _surface.path
	var side: float = path.side_of(car.position, car.index)
	if absf(side) < path.definition.half_width + 0.5:
		return path.banks[car.index] * car.right().dot(path.rights[car.index])
	var across: Vector2 = car.right() * 0.9
	var right: float = _surface.height_at(car.position + across, _beside(car, across))
	var left: float = _surface.height_at(car.position - across, _beside(car, -across))
	return (right - left) / 1.8


## The centreline point level with a spot near a car.
func _beside(car: CarState, offset: Vector2) -> int:
	return _surface.index_beside(car.position + offset, car.index)


## Move along the heading (or, in a spin, the way the car was going) plus any sideways slide.
func _travel(car: CarState, delta: float) -> void:
	var direction: float = car.spin_heading if car.spin_left > 0.0 else car.heading
	var moved: Vector2 = (
			MathUtils.forward(direction) * car.speed + car.right() * car.side_speed
	)
	var heading_before: float = car.heading
	_walls.move(car, car.position + moved * delta)
	if car.wall_time > 0.25 or absf(car.heading - heading_before) > 0.02:
		# A wall soaks up the slide.
		car.side_speed *= 0.3
		car.yaw_rate *= 0.3
		if car.spin_left > 0.0:
			car.spin_left = 0.0
			car.heading = car.spin_heading
	car.wall_time = maxf(0.0, car.wall_time - delta)
	car.wall_pause = maxf(0.0, car.wall_pause - delta)
	car.spark_time = maxf(0.0, car.spark_time - delta)
	car.sound_pause = maxf(0.0, car.sound_pause - delta)


## Set the body on the ground, easing its tilt so that bumps don't shake it.
func _settle_body(car: CarState, slope: float, bank: float, delta: float) -> void:
	car.height = _surface.height_at(car.position, car.index)
	car.pitch += (slope - car.pitch) * minf(1.0, delta * 6.0)
	var lean: float = car.steer * minf(absf(car.speed) / 45.0, 1.0) * 0.02 - bank
	car.roll += (lean - car.roll) * minf(1.0, delta * 4.0)
	car.roll = clampf(car.roll, -MOST_ROLL, MOST_ROLL)


## Find the car's new place on the lap.
func _track_progress(car: CarState) -> void:
	var path: TrackPath = _surface.path
	var index: int = path.nearest(car.position, car.index)
	var steps: int = MathUtils.loop_steps(car.index, index, path.count)
	# A jump to another part of the circuit doesn't count as distance covered.
	car.index_step = steps if absi(steps) < 60 else 0
	car.progress += car.index_step
	car.last_index = car.index
	car.index = index
