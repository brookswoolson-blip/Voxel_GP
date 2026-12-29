class_name RaceCamera
extends Camera3D
## Watches the player's car from behind, or from the driver's seat.

const CHASE_DISTANCE = 7.2
const CHASE_HEIGHT = 2.5
const LEAST_CLEARANCE = 1.3
## How quickly the chase camera swings round behind the car.
const SWING_RATE = 9.0
const SEAT_SIDE = -0.36
## Degrees the view looks down, which puts the horizon a third of the way from the top.
const LOOK_DOWN = 7.7
const FIELD_OF_VIEW = 46.0
## The view widens by up to this share with speed.
const SPEED_WIDENING = 0.16
const TOP_SPEED = 98.0
const SIGHT = 2600.0

var is_cockpit: bool = false

var _surface: TrackSurface
var _heading: float = 0.0
var _is_placed: bool = false


## Needs the land, to stay above it.
func _init(surface: TrackSurface) -> void:
	_surface = surface
	name = "RaceCamera"
	far = SIGHT
	near = 0.12


## Move with a car. The first call after a jump goes straight to its place.
func follow(car: CarState, delta: float) -> void:
	var share: float = minf(1.0, delta * SWING_RATE) if _is_placed else 1.0
	_heading += MathUtils.wrap_angle(car.heading - _heading) * share
	if is_cockpit:
		_heading = car.heading
		_sit_in(car)
	else:
		_stand_behind(car)
	var widening: float = 1.0 - SPEED_WIDENING * minf(1.0, absf(car.speed) / TOP_SPEED)
	fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FIELD_OF_VIEW / 2.0)) / widening))
	if not _is_placed:
		reset_physics_interpolation()
		_is_placed = true


## Go straight to the car next time instead of swinging there.
func jump() -> void:
	_is_placed = false


## The driver's eyes, in the left seat.
func _sit_in(car: CarState) -> void:
	var ahead: float = car.spec.cockpit["eye"][0]
	var seat: Vector2 = car.forward() * ahead + car.right() * SEAT_SIDE
	var eye: float = car.spec.cockpit["eye"][1] + car.pitch * ahead
	position = MathUtils.to_world(car.position + seat, car.height + eye)
	rotation = Vector3(
			deg_to_rad(-LOOK_DOWN) + clampf(car.pitch, -0.25, 0.25), -_heading, 0.0
	)


## Behind and above the car, but never in the ground.
func _stand_behind(car: CarState) -> void:
	var place: Vector2 = car.position - MathUtils.forward(_heading) * CHASE_DISTANCE
	var index: int = _surface.index_beside(place, car.index)
	var ground: float = _surface.height_at(place, index)
	var height: float = maxf(car.height + CHASE_HEIGHT, ground + LEAST_CLEARANCE)
	position = MathUtils.to_world(place, height)
	rotation = Vector3(deg_to_rad(-LOOK_DOWN), -_heading, 0.0)
