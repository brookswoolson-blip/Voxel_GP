class_name DashGauges
extends RefCounted
## Draws a car's instruments: round dials, or a digital display with a bar of lights.

const SWEEP_FROM = 0.75 * PI
const SWEEP = 1.5 * PI
const RED_FROM = 0.82
const LIGHTS = 24
const GREEN = Color(0.294, 0.89, 0.478)

var _canvas: CanvasItem
var _look: Dictionary
var _unit: float
## Readings as shares of full scale, and the speed as a number with its label.
var _speed_share: float
var _rev_share: float
var _speed_text: String
var _speed_label: String


## Draws on `canvas`, where `unit` is a hundredth of its height.
func _init(canvas: CanvasItem, look: Dictionary, unit: float) -> void:
	_canvas = canvas
	_look = look
	_unit = unit


## Take the readings to show.
func read(car: CarState, metric: bool) -> void:
	_speed_share = absf(car.speed) / (car.spec.top_speed + 9.0)
	_rev_share = car.rpm / (car.spec.redline * 1.2)
	_speed_text = str(roundi(Units.shown_speed(absf(car.speed), metric)))
	_speed_label = Units.speed_label(metric)


## Draw the set of instruments this car has round a middle point.
func draw_set(middle: Vector2) -> void:
	match _look["gauges"]:
		"twin":
			_draw_pair(middle, 11.0, 2.0, 9.0)
		"quad":
			_draw_pair(middle, 10.0, 2.0, 8.5)
			_draw_dial(middle, Vector2(-21.0, 4.0), 4.0, 0.5)
			_draw_dial(middle, Vector2(21.0, 4.0), 4.0, 0.62)
		"triple":
			_draw_dial(middle, Vector2(0.0, 1.0), 9.5, _rev_share, "RPM", true)
			_draw_dial(middle, Vector2(-17.0, 3.0), 7.0, _speed_share, _speed_label)
			_draw_dial(middle, Vector2(17.0, 3.0), 6.0, 0.55)
		"tubes":
			for side: float in [-11.0, 11.0]:
				var spot: Vector2 = middle + Vector2(side, 1.0) * _unit
				_canvas.draw_circle(spot, 10.5 * _unit, Color(0.05, 0.05, 0.05))
			_draw_pair(middle, 11.0, 2.0, 8.4)
		"rx8":
			_draw_big_tachometer(middle)
		"cluster":
			_draw_cluster(middle)
		_:
			_draw_digital(middle)


## The speedometer and the rev counter side by side.
func _draw_pair(middle: Vector2, apart: float, down: float, radius: float) -> void:
	_draw_dial(middle, Vector2(-apart, down), radius, _speed_share, _speed_label)
	_draw_dial(middle, Vector2(apart, down), radius, _rev_share, "RPM", true)


## One dial at an offset from the middle, all in units.
func _draw_dial(
		middle: Vector2,
		offset: Vector2,
		size: float,
		share: float,
		text: String = "",
		has_redline: bool = false
) -> void:
	var spot: Vector2 = middle + offset * _unit
	var radius: float = size * _unit
	_canvas.draw_circle(spot, radius * 1.12, DashShapes.shade(_look["trim"]))
	_canvas.draw_circle(spot, radius, DashShapes.shade(_look["face"]))
	_draw_ticks(spot, radius)
	if has_redline:
		var from: float = SWEEP_FROM + SWEEP * RED_FROM
		var red := Color(0.93, 0.2, 0.2)
		_canvas.draw_arc(
				spot, radius * 0.9, from, SWEEP_FROM + SWEEP, 12, red, radius * 0.09
		)
	if not text.is_empty():
		_write(
				text,
				spot + Vector2(0.0, radius * 0.6),
				radius * 0.26,
				Color(0.81, 0.81, 0.81)
		)
	_draw_needle(spot, radius, share)


## The marks round a dial, every other one longer.
func _draw_ticks(spot: Vector2, radius: float) -> void:
	for tick: int in 11:
		var way: Vector2 = Vector2.from_angle(SWEEP_FROM + SWEEP * tick / 10.0) * radius
		var inner: float = 0.84 if tick % 2 == 1 else 0.74
		_canvas.draw_line(
				spot + way * inner,
				spot + way * 0.94,
				Color(0.91, 0.91, 0.91),
				radius * 0.06
		)


## The needle, from its place at nothing (0) to the end of the dial (1).
func _draw_needle(spot: Vector2, radius: float, share: float) -> void:
	var needle: Vector2 = (
			Vector2.from_angle(SWEEP_FROM + SWEEP * clampf(share, 0.0, 1.0)) * radius
	)
	var colour: Color = DashShapes.shade(_look["needle"])
	_canvas.draw_line(spot - needle * 0.12, spot + needle * 0.82, colour, radius * 0.08)
	_canvas.draw_circle(spot, radius * 0.1, Color(0.13, 0.13, 0.13))


## A large rev counter with the speed written in it, between two small dials.
func _draw_big_tachometer(middle: Vector2) -> void:
	var hood: Color = DashShapes.shade(_look["dash"], 0.6)
	for side: float in [-17.0, 17.0]:
		_canvas.draw_circle(middle + Vector2(side, 3.0) * _unit, 8.0 * _unit, hood)
	_canvas.draw_circle(middle, 12.0 * _unit, hood)
	_draw_dial(middle, Vector2(0.0, 1.0), 10.0, _rev_share, "", true)
	_draw_dial(middle, Vector2(-17.0, 3.0), 6.0, 0.5)
	_draw_dial(middle, Vector2(17.0, 3.0), 6.0, 0.6)
	_write(
			_speed_text,
			middle + Vector2(0.0, 6.0) * _unit,
			5.0 * _unit,
			Color(0.92, 0.95, 1.0)
	)


## Two large dials with two small ones on either side.
func _draw_cluster(middle: Vector2) -> void:
	_draw_pair(middle, 12.0, 1.0, 8.5)
	for side: float in [-23.5, 23.5]:
		_draw_dial(middle, Vector2(side, -4.0), 3.6, 0.3)
		_draw_dial(middle, Vector2(side, 4.5), 3.6, 0.55)


## A dark screen with the speed in figures under an arch of rev lights.
func _draw_digital(middle: Vector2) -> void:
	var is_amber: bool = _look["gauges"] == "s2k"
	var corner: Vector2 = middle + Vector2(-20.0, -8.0) * _unit
	var size := Vector2(40.0, 17.0) * _unit
	_canvas.draw_rect(Rect2(corner, size), Color(0.024, 0.027, 0.027))
	var reach: float = (15.0 if is_amber else 13.0) * _unit
	for light: int in LIGHTS:
		var angle: float = PI * (1.12 + 0.76 * light / (LIGHTS - 1))
		var spot := Vector2(middle.x, corner.y + size.y + 2.0 * _unit)
		spot += Vector2(cos(angle), sin(angle) * 0.9) * reach
		var square := Rect2(spot - Vector2.ONE * 1.1 * _unit, Vector2.ONE * 2.2 * _unit)
		_canvas.draw_rect(square, _light_colour(float(light) / LIGHTS, is_amber))
	var ink := Color(1.0, 0.69, 0.25) if is_amber else Color(0.36, 0.94, 0.54)
	var base: float = corner.y + size.y - 2.0 * _unit
	_write(_speed_text, Vector2(middle.x, base), 6.5 * _unit, ink)
	_write(_speed_label, Vector2(middle.x + 11.0 * _unit, base), 2.4 * _unit, ink)


## The colour of one rev light, by its place in the arch.
func _light_colour(place: float, is_amber: bool) -> Color:
	if place >= _rev_share:
		return Color(0.106, 0.114, 0.114)
	if _look["one_colour"]:
		return GREEN
	if place > RED_FROM:
		return Color(1.0, 0.19, 0.19)
	if is_amber:
		return Color(1.0, 0.6, 0.11)
	return Color(0.957, 0.827, 0.227) if place > 0.6 else GREEN


## Text centred on a point, standing on it.
func _write(text: String, base: Vector2, font_size: float, colour: Color) -> void:
	var size: int = maxi(6, int(font_size))
	var width: float = (
			UiStyle.BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	)
	var start: Vector2 = base - Vector2(width / 2.0, 0.0)
	_canvas.draw_string(
			UiStyle.BOLD, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, colour
	)
