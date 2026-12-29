class_name TrackMap
extends Control
## The circuit from above, north up, with the start line and, in a race, the cars.

const POINTS_PER_CORNER = 4
const MARGIN = 0.07
const ROAD = Color(0.91, 0.91, 0.91)

var _outline := PackedVector2Array()
var _bounds: Rect2
var _start_heading: float = 0.0
var _cars: Array[CarState] = []


## Draws the frame, the circuit, the start line and the cars.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiStyle.PANEL)
	draw_rect(Rect2(0.0, 0.0, 4.0, size.y), UiStyle.RED)
	if _outline.is_empty():
		return
	var line := PackedVector2Array()
	for point: Vector2 in _outline:
		line.append(to_map(point))
	var width: float = maxf(3.0, minf(size.x, size.y) / 56.0)
	draw_polyline(line, Color(0.0, 0.0, 0.0, 0.6), width * 2.0, true)
	draw_polyline(line, ROAD, width, true)
	var across: Vector2 = MathUtils.right(_start_heading) * width * 1.5
	draw_line(line[0] - across, line[0] + across, UiStyle.RED, width)
	for car: CarState in _cars:
		_draw_car(car)


## Show a circuit without cars.
func show_path(path: TrackPath) -> void:
	_outline = PackedVector2Array()
	for index: int in range(0, path.count, POINTS_PER_CORNER):
		_outline.append(path.points[index])
	_outline.append(path.points[0])
	_start_heading = path.headings[0]
	_bounds = Rect2(_outline[0], Vector2.ZERO)
	for point: Vector2 in _outline:
		_bounds = _bounds.expand(point)
	queue_redraw()


## Show where the cars are now.
func show_cars(cars: Array[CarState]) -> void:
	_cars = cars
	queue_redraw()


## Where a place on the circuit is drawn.
func to_map(position: Vector2) -> Vector2:
	var room: float = minf(size.x, size.y) * (1.0 - 2.0 * MARGIN)
	var scale: float = room / maxf(_bounds.size.x, _bounds.size.y)
	return size / 2.0 + (position - _bounds.get_center()) * scale


## An opponent is a dot in its colour; the player is a red arrow.
func _draw_car(car: CarState) -> void:
	var spot: Vector2 = to_map(car.position)
	if not car.is_player:
		draw_circle(spot, 4.5, Color.BLACK)
		draw_circle(spot, 3.6, car.entry.colour())
		return
	var ahead: Vector2 = car.forward()
	var aside: Vector2 = car.right()
	var arrow: PackedVector2Array = [
		spot + ahead * 8.0,
		spot + aside * 6.0 - ahead * 6.0,
		spot - aside * 6.0 - ahead * 6.0
	]
	draw_colored_polygon(arrow, UiStyle.RED)
	arrow.append(arrow[0])
	draw_polyline(arrow, Color.WHITE, 1.5, true)
