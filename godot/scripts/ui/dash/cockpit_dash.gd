class_name CockpitDash
extends Control
## The view from the driver's seat: bonnet, pillars, mirror, dashboard, instruments and wheel,
## each drawn the way this model of car has them.

const DARK = Color(0.07, 0.07, 0.075)
## The top of the dashboard, in hundredths of the screen's height.
const DASH_TOP = 63.0

var _car: CarState
var _look: Dictionary
var _metric: bool
var _unit: float


## Takes the look of the dashboard from the car's file.
func _init(car: CarState, metric: bool) -> void:
	_car = car
	_look = car.spec.cockpit
	_metric = metric
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


## Draws from the back to the front: bonnet first, wheel last.
func _draw() -> void:
	_unit = size.y / 100.0
	if _look["bonnet"] > 0.0:
		_draw_bonnet()
	_draw_pillars()
	_draw_mirror()
	_draw_board()
	_draw_vents()
	_draw_console()
	_draw_binnacle()
	var gauges := DashGauges.new(self, _look, _unit)
	gauges.read(_car, _metric)
	gauges.draw_set(_at(0.5, 8.0))
	var hub := Vector2(size.x / 2.0, 96.0 * _unit)
	SteeringWheelArt.draw(self, _look, hub, _unit, _car.steer)


## A point at a share of the width and some units below the dashboard's top.
func _at(share: float, down: float, right: float = 0.0) -> Vector2:
	return Vector2(size.x * share + right * _unit, (DASH_TOP + down) * _unit)


## A front-engined car's bonnet, to the right of the driver.
func _draw_bonnet() -> void:
	var rise: float = _look["bonnet"]
	var colour: Color = _car.entry.colour()
	var hood: PackedVector2Array = DashShapes.curve(
			_at(0.12, 2.0), _at(0.66, -rise * 2.0), _at(1.1, 2.0)
	)
	draw_colored_polygon(hood, colour.darkened(0.22))
	var shine: PackedVector2Array = DashShapes.curve(
			_at(0.3, -rise * 0.55), _at(0.66, -rise * 1.05), _at(0.98, -rise * 0.4)
	)
	draw_polyline(shine, colour.lightened(0.05), 0.6 * _unit, true)


## The roof's edge and the windscreen pillars.
func _draw_pillars() -> void:
	var colour: Color = DashShapes.shade(_look["pillar"])
	draw_rect(Rect2(0.0, 0.0, size.x, 3.5 * _unit), colour)
	var low: float = (DASH_TOP + 4.0) * _unit
	var wide: float = size.x
	draw_colored_polygon(
			[
				Vector2.ZERO,
				Vector2(wide * 0.16, 0.0),
				Vector2(wide * 0.02, low),
				Vector2(0.0, low)
			],
			colour
	)
	draw_colored_polygon(
			[
				Vector2(wide, 0.0),
				Vector2(wide * 0.9, 0.0),
				Vector2(wide * 0.99, low),
				Vector2(wide, low)
			],
			colour
	)


## The mirror, hanging from the roof.
func _draw_mirror() -> void:
	var middle: float = size.x * 0.6
	var stem := Rect2(middle - 0.6 * _unit, 3.0 * _unit, 1.2 * _unit, 3.0 * _unit)
	draw_rect(stem, DashShapes.shade(_look["pillar"]))
	var frame := Rect2(middle - 9.0 * _unit, 5.5 * _unit, 18.0 * _unit, 5.0 * _unit)
	draw_rect(frame, DashShapes.shade(_look["pillar"], 1.4))
	draw_rect(frame.grow(-0.8 * _unit), Color(0.427, 0.514, 0.588))


## The dashboard itself, with its padded top edge and trim strip.
func _draw_board() -> void:
	var top: PackedVector2Array = DashShapes.curve(
			_at(0.0, 5.0), _at(0.5, -3.0), _at(1.0, 5.0)
	)
	var board: PackedVector2Array = top.duplicate()
	board.append(size)
	board.append(Vector2(0.0, size.y))
	draw_colored_polygon(board, DashShapes.shade(_look["dash"]))
	draw_polyline(top, DashShapes.shade(_look["dash_top"]), 2.0 * _unit, true)
	var strip: Color = DashShapes.shade(_look["trim"], 0.8)
	draw_line(_at(0.5, 13.0, 24.0), _at(1.0, 13.0), strip, 0.8 * _unit)


## Air vents at both ends and beside the instruments.
func _draw_vents() -> void:
	_draw_vent(_at(0.08, 10.0))
	_draw_vent(_at(0.5, 11.0, 34.0))
	if size.x > 150.0 * _unit:
		_draw_vent(_at(0.93, 10.0))


## One vent, round or square.
func _draw_vent(middle: Vector2) -> void:
	if _look["round_vents"]:
		draw_circle(middle, 4.2 * _unit, DashShapes.shade(_look["trim"]))
		draw_circle(middle, 3.2 * _unit, DARK)
		for row: float in [-1.5, 0.0, 1.5]:
			var slat: Vector2 = middle + Vector2(0.0, row * _unit)
			var half := Vector2(3.0 * _unit, 0.0)
			draw_line(slat - half, slat + half, Color(0.2, 0.2, 0.2), 0.6 * _unit)
		return
	var frame := Vector2(10.0, 5.2) * _unit
	draw_rect(Rect2(middle - frame / 2.0, frame), DARK)
	for row: int in range(-2, 3):
		var slat := Rect2(
				middle + Vector2(-4.4, row - 0.25) * _unit, Vector2(8.8, 0.5) * _unit
		)
		draw_rect(slat, Color(0.173, 0.173, 0.188))


## The centre console with its radio, and a start button if the car has one.
func _draw_console() -> void:
	var width: float = 40.0 if _look["wide_tunnel"] else 22.0
	var corner: Vector2 = _at(0.5, 16.0, 27.0)
	draw_rect(
			Rect2(corner, Vector2(width * _unit, size.y)),
			DashShapes.shade(_look["dash"], 0.78)
	)
	draw_rect(Rect2(_at(0.5, 19.0, 29.0), Vector2(18.0, 6.0) * _unit), DARK)
	var ink := Color(0.247, 0.82, 0.478)
	_write("FM 98.1", _at(0.5, 23.4, 30.5), 3.4, ink)
	for button: int in 4:
		var place := Rect2(
				_at(0.5, 27.0, 29.5 + button * 4.4), Vector2(3.4, 2.0) * _unit
		)
		draw_rect(place, Color(0.333, 0.341, 0.361))
	if _look["start_button"]:
		draw_circle(_at(0.5, 12.0, -27.0), 2.4 * _unit, Color(0.69, 0.063, 0.1))
		_write("START", _at(0.5, 12.5, -28.9), 1.3, Color.WHITE)


## The hood over the instruments: square, rounded, or wrapped round the driver.
func _draw_binnacle() -> void:
	var shadow: Color = DashShapes.shade(_look["dash"], 0.6)
	if _look["binnacle"] not in ["rect", "wrap"]:
		var arch: PackedVector2Array = DashShapes.ellipse(
				_at(0.5, 10.0), Vector2(26.0, 13.0) * _unit, PI, TAU
		)
		arch.append(_at(0.5, 20.0, 26.0))
		arch.append(_at(0.5, 20.0, -26.0))
		draw_colored_polygon(arch, shadow)
		return
	var half: float = 27.0 if _look["gauges"] == "cluster" else 23.0
	draw_colored_polygon(
			[
				_at(0.5, 20.0, -half),
				_at(0.5, -1.0, 2.0 - half),
				_at(0.5, -1.0, half - 2.0),
				_at(0.5, 20.0, half),
			],
			shadow
	)
	var brow := Rect2(
			_at(0.5, -2.5, 2.0 - half), Vector2(half * 2.0 - 4.0, 2.0) * _unit
	)
	draw_rect(brow, DashShapes.shade(_look["dash_top"]))
	if _look["binnacle"] == "wrap":
		var pod := Rect2(_at(0.5, 2.0, half - 1.0), Vector2(14.0, 18.0) * _unit)
		draw_rect(pod, DashShapes.shade(_look["dash"], 0.7))
		for row: int in 3:
			var slot := Rect2(
					_at(0.5, 4.0 + row * 5.0, half + 1.0), Vector2(10.0, 3.0) * _unit
			)
			draw_rect(slot, DARK)


## Text standing on a point; its height is in units.
func _write(text: String, base: Vector2, height: float, colour: Color) -> void:
	var font_size: int = maxi(6, int(height * _unit))
	draw_string(
			UiStyle.BOLD, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour
	)
