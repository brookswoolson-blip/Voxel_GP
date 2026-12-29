class_name DriveRecorder
extends RefCounted
## Writes down what every controller says and what the player's car does, to find out what turned
## it. One line of comma-separated values for every other tick; the Y button marks a moment.

const FILE_NAME = "drive_log_%s.csv"
const COLUMNS = (
		"time,marked,stick_used,throttle,brake,steer,heading_deg,camera_deg,speed,side_speed,"
		+ "place_x,place_y,shoved_m,side_of_track,surface,wall_time,spin_left,nearest_car_m,"
		+ "frames_per_second,pads"
)
const TICKS_PER_ROW = 2
const DECIMALS = 0.0001

var path: String

var _file: FileAccess
var _ticks: int = 0
var _was_at: Vector2 = Vector2.INF


## How far a car is from where its own motion would have taken it: other cars or walls moved it.
static func shove(car: CarState, was_at: Vector2, delta: float) -> float:
	if was_at == Vector2.INF:
		return 0.0
	return (car.position - was_at - car.velocity() * delta).length()


## Every connected controller with its number, name and left stick.
static func describe_pads() -> String:
	var pads := PackedStringArray()
	for device: int in Input.get_connected_joypads():
		var stick: float = Input.get_joy_axis(device, JOY_AXIS_LEFT_X)
		var name: String = Input.get_joy_name(device).replace(",", " ")
		pads.append("%d:%s:%.4f" % [device, name, stick])
	return "|".join(pads)


## Opens a new file in a folder, or in the user folder if that one can't be written to.
func _init(folder: String) -> void:
	var stamp: String = Time.get_datetime_string_from_system().replace(":", "-")
	path = folder.path_join(FILE_NAME % stamp)
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null:
		path = "user://".path_join(FILE_NAME % stamp)
		_file = FileAccess.open(path, FileAccess.WRITE)
	if _file != null:
		_file.store_line(COLUMNS)


## Write down one tick, after the car has moved.
func record(
		session: RaceSession, input: DriverInput, camera_heading: float, delta: float
) -> void:
	var shoved: float = shove(session.player, _was_at, delta)
	_was_at = session.player.position
	_ticks += 1
	if _file == null or (_ticks % TICKS_PER_ROW != 0 and shoved < 0.02):
		return
	var values: Array[float] = _values(session, input, camera_heading, shoved)
	var cells := PackedStringArray()
	for value: float in values:
		cells.append(str(snappedf(value, DECIMALS)))
	cells.append(describe_pads())
	_file.store_line(",".join(cells))


## The figures of one line, in the order of the columns.
func _values(
		session: RaceSession, input: DriverInput, camera_heading: float, shoved: float
) -> Array[float]:
	var car: CarState = session.player
	return [
		session.race_time,
		1.0 if Input.is_joy_button_pressed(0, JOY_BUTTON_Y) else 0.0,
		input.steer,
		input.throttle,
		input.brake,
		car.steer,
		rad_to_deg(car.heading),
		rad_to_deg(camera_heading),
		car.speed,
		car.side_speed,
		car.position.x,
		car.position.y,
		shoved,
		session.circuit.path.side_of(car.position, car.index),
		float(car.surface),
		car.wall_time,
		car.spin_left,
		_nearest_car(session),
		Engine.get_frames_per_second(),
	]


## The distance to the closest opponent, or -1 without any.
func _nearest_car(session: RaceSession) -> float:
	var nearest: float = INF
	for car: CarState in session.cars:
		if car != session.player:
			nearest = minf(nearest, car.position.distance_to(session.player.position))
	return nearest if nearest < INF else -1.0
