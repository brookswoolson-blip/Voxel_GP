extends GutTest
## Checks that every steering wheel can be drawn.


func test_every_cars_wheel() -> void:
	var canvas := Canvas.new()
	add_child_autofree(canvas)
	await wait_process_frames(2)
	assert_eq(canvas.draws, 99)


func test_every_number_of_spokes_is_known() -> void:
	for spec: CarSpec in Fixtures.cars().cars:
		assert_true(SteeringWheelArt.SPOKES.has(int(spec.cockpit["spokes"])), spec.id)


func test_performance_of_drawing() -> void:
	var canvas := Canvas.new()
	add_child_autofree(canvas)
	await wait_process_frames(2)
	assert_gt(canvas.draws, 0)
	assert_lt(canvas.spent_ms, 150.0, "ninety-nine wheels")


class Canvas:
	extends Node2D
	var draws: int = 0
	var spent_ms: float = 0.0

	func _draw() -> void:
		var start: int = Time.get_ticks_usec()
		for spec: CarSpec in Fixtures.cars().cars:
			for steer: float in [-1.0, 0.0, 1.0]:
				SteeringWheelArt.draw(
						self, spec.cockpit, Vector2(300.0, 300.0), 7.0, steer
				)
				draws += 1
		spent_ms = (Time.get_ticks_usec() - start) / 1000.0
