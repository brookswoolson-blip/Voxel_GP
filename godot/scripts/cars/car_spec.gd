class_name CarSpec
extends RefCounted
## One model of car as described by its JSON file, with figures converted to metric.

const WATTS_PER_HP = 745.7
const NM_PER_LBFT = 1.3558
const FUEL_KG_PER_LITRE = 0.745
const DRIVER_KG = 75.0
## Share of the engine's power that reaches the wheels.
const DRIVE_EFFICIENCY = 0.85

var id: String
var title: String
var model: String
var car_class: String
var pace: float
var skill: float
var paint_names: Array[String] = []
var paint_colours: Array[Color] = []
var line_biases: Array[float] = []

# Shape, in metres from the car's middle.
var length: float
var half_width: float
var body_height: float
var axles: Vector2
var wheel_radius: float
var wheel_sides: Vector2
var contact_radius: float
var engine_at: float
var wheelbase: float

# Weight, power and grip.
var dry_mass: float
var fuel_capacity: float
var wheel_power: float
var peak_torque: float
var top_speed: float
var front_weight: float
## Share of the drive that goes to the front wheels.
var front_drive: float
var lateral_grip: float
var has_abs: bool
var launch_factor: float
var drag_area: float
var is_limited: bool

# Gearbox.
var ratios := PackedFloat32Array()
var final_drive: float
var tyre_radius: float
var redline: float
var power_peak_rpm: float
var torque_peak_rpm: float
var shift_time: float
var is_electric: bool
var battery_joules: float

var engine_sound: String
var idle_rpm: float
var cockpit: Dictionary


## Drive force share, wheels driven: "F", "R" or "A".
static func _front_share(wheels: String) -> float:
	match wheels:
		"F":
			return 1.0
		"A":
			return 0.4
	return 0.0


## Reads a car file's contents and converts its figures.
func _init(data: Dictionary) -> void:
	id = data["id"]
	title = data["name"]
	model = data["model"]
	car_class = data["car_class"]
	pace = data["pace"]
	skill = data["skill"]
	engine_sound = data["engine"]["sound"]
	idle_rpm = data["engine"]["idle_rpm"]
	cockpit = data["cockpit"]
	for paint: Dictionary in data["paints"]:
		paint_names.append(paint["name"])
		paint_colours.append(JsonFile.to_colour(paint["colour"]))
		line_biases.append(paint["line_bias"])
	_read_shape(data["shape"])
	_read_physics(data["physics"])
	_read_gearbox(data["gearbox"])


## The full name of one of its paints, as shown in lists.
func full_name(paint: int) -> String:
	return "%s · %s" % [title, paint_names[paint]]


## The car's size and where things sit on it.
func _read_shape(shape: Dictionary) -> void:
	length = shape["length"]
	half_width = shape["half_width"]
	body_height = shape["height"]
	axles = Vector2(shape["axles"][0], shape["axles"][1])
	wheel_radius = shape["wheel_radius"]
	wheel_sides = Vector2(shape["wheel_sides"][0], shape["wheel_sides"][1])
	contact_radius = shape["contact_radius"]
	engine_at = shape["engine_at"]
	wheelbase = maxf(2.2, length * 0.58)


## Weight, power, grip and drag.
func _read_physics(physics: Dictionary) -> void:
	fuel_capacity = physics["tank_litres"] * FUEL_KG_PER_LITRE
	dry_mass = physics["curb_kg"] - fuel_capacity + DRIVER_KG
	wheel_power = physics["power_hp"] * WATTS_PER_HP * DRIVE_EFFICIENCY
	peak_torque = physics["torque_lbft"] * NM_PER_LBFT
	top_speed = physics["top_mph"] * Units.MPS_PER_MPH
	front_weight = physics["front_weight"]
	front_drive = _front_share(physics["driven_wheels"])
	lateral_grip = physics["lateral_g"]
	has_abs = physics["abs"]
	launch_factor = physics["launch_factor"]
	drag_area = physics["drag_area"]
	is_limited = physics["limited"]


## Gears, revs and, for an electric car, its battery.
func _read_gearbox(gearbox: Dictionary) -> void:
	ratios = PackedFloat32Array(gearbox["ratios"])
	final_drive = gearbox["final_drive"]
	tyre_radius = gearbox["tyre_radius"]
	redline = gearbox["redline"]
	power_peak_rpm = gearbox["power_peak_rpm"]
	torque_peak_rpm = gearbox["torque_peak_rpm"]
	shift_time = gearbox["shift_time"]
	is_electric = gearbox["electric"]
	battery_joules = gearbox["battery_kwh"] * 3.6e6
