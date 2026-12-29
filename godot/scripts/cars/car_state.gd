class_name CarState
extends RefCounted
## Everything about one car during a race: where it is, how it moves, and what has happened to it.

var entry: CarEntry
var spec: CarSpec
var is_player: bool
var title: String

# Tuned figures: opponents get more of everything at higher difficulty.
var wheel_power: float
var peak_torque: float
var top_speed: float
var lateral_grip: float
var tyre_radius: float

# Movement.
var position: Vector2 = Vector2.ZERO
var height: float = 0.0
var heading: float = 0.0
var speed: float = 0.0
var side_speed: float = 0.0
var yaw_rate: float = 0.0
## How hard the tyres and the air push it along, in m/s²; it shifts weight between the axles.
var acceleration: float = 0.0
var steer: float = 0.0
var throttle: float = 0.0
var is_braking: bool = false
var pitch: float = 0.0
var roll: float = 0.0
## How hard the tyres are sliding, 0 to 1.
var slip: float = 0.0
var surface: TrackSurface.Kind = TrackSurface.Kind.ASPHALT
var travelled: float = 0.0

# Place on the lap.
var index: int = 0
var last_index: int = 0
var index_step: int = 0
## Centreline points covered since the start line; negative on the grid.
var progress: float = 0.0

# Engine and tyres.
var gear: int = 0
var rpm: float = 0.0
var shift_left: float = 0.0
var engine_health: float = 1.0
var fuel: float = 0.0
var charge: float = 1.0
var tyre_wear: float = 0.0

# Grip: dry, now, and the corner speed it allows compared with an average car.
var dry_grip: float = 1.0
var wet_grip: float = 1.0
var corner_factor: float = 1.0

# The air around it.
var tow: float = 0.0
var pushed: float = 0.0
var side_pull: float = 0.0
var side_drag: float = 0.0

# Arcade spins.
var spin_left: float = 0.0
var spin_side: float = 1.0
var spin_heading: float = 0.0

# Walls and other cars.
var wall_time: float = 0.0
var wall_pause: float = 0.0
var spark_time: float = 0.0
var spark_spot: Vector2 = Vector2.ZERO
var sound_pause: float = 0.0
var dents: Array[CarDent] = []

# Its driver, for CPU cars.
var driver_skill: float = 1.0
var aggression: float = 0.0
var line_bias: float = 0.0
var target_side: float = 0.0
var off_track_time: float = 0.0
var check_time: float = 0.0
var check_progress: float = 0.0

# Breaking down.
var is_broken: bool = false
var is_parked: bool = false
var is_ghost: bool = false
var broken_reason: String = ""
var broken_time: float = 0.0
var breakdown_at: float = INF
var pull_off_side: float = 0.0


## Puts a fresh car on the grid; `boost` is extra power for CPU cars.
func _init(car_entry: CarEntry, player: bool, boost: float = 1.0) -> void:
	entry = car_entry
	spec = car_entry.spec
	is_player = player
	title = "You · " + spec.title if player else car_entry.full_name()
	wheel_power = spec.wheel_power * boost ** 3
	peak_torque = spec.peak_torque * boost ** 3
	top_speed = spec.top_speed * boost
	lateral_grip = spec.lateral_grip * boost * boost
	tyre_radius = spec.tyre_radius * boost
	line_bias = spec.line_biases[car_entry.paint]
	if spec.is_electric:
		top_speed = redline_speed()
	reset_condition()


## The road speed at the redline in top gear.
func redline_speed() -> float:
	var ratio: float = spec.ratios[-1] * spec.final_drive
	return spec.redline * PI / 30.0 / ratio * tyre_radius


## Mass now, with the fuel that is left.
func mass() -> float:
	return spec.dry_mass + fuel


## The unit vector the car points along.
func forward() -> Vector2:
	return MathUtils.forward(heading)


## The unit vector to the car's right.
func right() -> Vector2:
	return MathUtils.right(heading)


## The car's velocity over the ground.
func velocity() -> Vector2:
	return forward() * speed + right() * side_speed


## Stand still at a place on the map.
func stand_at(place: Vector2, direction: float, centreline_index: int) -> void:
	position = place
	heading = direction
	index = centreline_index
	last_index = centreline_index
	speed = 0.0
	side_speed = 0.0
	yaw_rate = 0.0
	spin_left = 0.0
	steer = 0.0
	off_track_time = 0.0


## Full tank, fresh tyres, sound engine.
func reset_condition() -> void:
	fuel = spec.fuel_capacity
	charge = 1.0
	tyre_wear = 0.0
	acceleration = 0.0
	slip = 0.0
	gear = 0
	shift_left = 0.0
	engine_health = 1.0
	rpm = spec.idle_rpm


## Work out the grip with the road as wet as it is now (1 is dry).
func set_wet_grip(share: float) -> void:
	wet_grip = share
	corner_factor = sqrt(dry_grip * share)


## Whether the air around it no longer matters: it has broken down.
func is_out() -> bool:
	return is_broken or is_parked or is_ghost
