class_name RaceCamera
extends Camera3D
## Watches the player's car from behind, or from the driver's seat.

const CHASE_DISTANCE = 7.2
const CHASE_HEIGHT = 2.5
const LEAST_CLEARANCE = 1.3
## Looking round, the camera keeps this far inside walls and fences, from this angle on (radians).
const WALL_GAP = 0.5
const FULL_PULL_ANGLE = 0.5
## Nearer than this it would be inside the car.
const LEAST_DISTANCE = 0.6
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
## Where the right stick points, to look round the car from behind.
var look_stick: Vector2 = Vector2.ZERO

var _surface: TrackSurface
var _look := CameraLook.new()
var _heading: float = 0.0
## How far behind the car the camera stands now.
var _distance: float = CHASE_DISTANCE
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
		_look.reset()
		_sit_in(car)
	else:
		_look.turn(look_stick, delta)
		_distance = lerpf(_distance, _room_behind(car), share)
		_stand_behind(car)
	var widening: float = 1.0 - SPEED_WIDENING * minf(1.0, absf(car.speed) / TOP_SPEED)
	fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(FIELD_OF_VIEW / 2.0)) / widening))
	if not _is_placed:
		reset_physics_interpolation()
		_is_placed = true


## Go straight to the car next time instead of swinging there.
func jump() -> void:
	_is_placed = false
	_look.reset()


## The driver's eyes, in the left seat.
func _sit_in(car: CarState) -> void:
	var ahead: float = car.spec.cockpit["eye"][0]
	var seat: Vector2 = car.forward() * ahead + car.right() * SEAT_SIDE
	var eye: float = car.spec.cockpit["eye"][1] + car.pitch * ahead
	position = MathUtils.to_world(car.position + seat, car.height + eye)
	rotation = Vector3(
			deg_to_rad(-LOOK_DOWN) + clampf(car.pitch, -0.25, 0.25), -_heading, 0.0
	)


## Behind and above the car, or to the side the stick asks for, but never in the ground.
func _stand_behind(car: CarState) -> void:
	var facing: float = _heading + _look.angle
	var place: Vector2 = car.position - MathUtils.forward(facing) * _distance
	var index: int = _surface.index_beside(place, car.index)
	var ground: float = _surface.height_at(place, index)
	var height: float = maxf(car.height + CHASE_HEIGHT, ground + LEAST_CLEARANCE)
	position = MathUtils.to_world(place, height)
	rotation = Vector3(deg_to_rad(-LOOK_DOWN), -facing, 0.0)


## How far from the car the camera can stand without passing a wall while it looks round. The
## ordinary view from behind keeps its full distance.
func _room_behind(car: CarState) -> float:
	var away: Vector2 = -MathUtils.forward(_heading + _look.angle) * CHASE_DISTANCE
	var outward: float = away.dot(_surface.path.rights[car.index])
	var side: float = _surface.path.side_of(car.position, car.index)
	var room: float = _surface.open_width(car.index, outward) - WALL_GAP
	var gap: float = maxf(0.0, room - side * signf(outward))
	var share: float = minf(1.0, gap / maxf(absf(outward), 0.001))
	var pull: float = minf(1.0, absf(_look.angle) / FULL_PULL_ANGLE)
	return maxf(LEAST_DISTANCE, CHASE_DISTANCE * lerpf(1.0, share, pull))
