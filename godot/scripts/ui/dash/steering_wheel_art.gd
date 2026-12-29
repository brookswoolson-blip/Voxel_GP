class_name SteeringWheelArt
extends RefCounted
## Draws a car's steering wheel, turned as far as the driver is turning it.

const RADIUS = 40.0
const MOST_TURN = 1.9
## The angles of the spokes, by how many there are.
const SPOKES: Dictionary[int, Array] = {
	2: [0.12, PI - 0.12],
	3: [0.0, PI, PI / 2.0],
	4: [0.28, PI - 0.28, PI / 2.0 + 0.42, PI / 2.0 - 0.42],
}


## Draw the wheel round a middle point; unit is a hundredth of the screen's height.
static func draw(
		canvas: CanvasItem, look: Dictionary, middle: Vector2, unit: float, steer: float
) -> void:
	canvas.draw_set_transform(middle, steer * MOST_TURN)
	var is_thin: bool = look["thin_rim"]
	var rim: Color = DashShapes.shade(look["rim"])
	var thickness: float = (2.6 if is_thin else 4.6) * unit
	var radius: float = RADIUS * unit
	for angle: float in SPOKES[int(look["spokes"])]:
		var end: Vector2 = Vector2.from_angle(angle) * (radius - thickness * 0.3)
		canvas.draw_line(Vector2.ZERO, end, rim, (1.6 if is_thin else 5.0) * unit, true)
	canvas.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 72, rim, thickness, true)
	var shine: Color = DashShapes.shade(look["rim"], 1.9)
	canvas.draw_arc(
			Vector2.ZERO,
			radius - thickness * 0.2,
			-2.6,
			-0.55,
			32,
			shine,
			thickness * 0.22,
			true
	)
	_draw_hub(canvas, look, unit)
	canvas.draw_set_transform(Vector2.ZERO)


## The middle of the wheel: a pad, a pad with a star, or a bare metal boss.
static func _draw_hub(canvas: CanvasItem, look: Dictionary, unit: float) -> void:
	var is_thin: bool = look["thin_rim"]
	match look["hub"]:
		"pad":
			var pad: PackedVector2Array = DashShapes.ellipse(
					Vector2.ZERO, Vector2(12.0, 9.0) * unit
			)
			canvas.draw_colored_polygon(pad, DashShapes.shade(look["rim"], 1.25))
			var bar := Rect2(Vector2(-4.0, -5.5) * unit, Vector2(8.0, 1.2) * unit)
			canvas.draw_rect(bar, DashShapes.shade(look["rim"], 1.6))
		"star":
			var pad: PackedVector2Array = DashShapes.ellipse(
					Vector2.ZERO, Vector2(11.0, 8.5) * unit
			)
			canvas.draw_colored_polygon(pad, DashShapes.shade(look["rim"], 1.3))
			var trim: Color = DashShapes.shade(look["trim"])
			var star := Vector2(0.0, -2.0 * unit)
			canvas.draw_arc(star, 3.0 * unit, 0.0, TAU, 32, trim, 0.7 * unit)
			for point: int in 3:
				var way: Vector2 = Vector2.from_angle(TAU * point / 3.0 - PI / 2.0)
				canvas.draw_line(star, star + way * 3.0 * unit, trim, 0.7 * unit)
		_:
			var boss: float = (4.0 if is_thin else 6.5) * unit
			canvas.draw_circle(Vector2.ZERO, boss, DashShapes.shade(look["rim"], 1.2))
			var cap: float = (1.8 if is_thin else 2.8) * unit
			canvas.draw_circle(Vector2.ZERO, cap, Color(0.72, 0.72, 0.72))
