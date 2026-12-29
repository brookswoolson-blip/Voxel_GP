extends GutTest
## Checks that every kind of instruments can be drawn.


func test_every_cars_instruments() -> void:
	var canvas := Canvas.new()
	for spec: CarSpec in Fixtures.cars().cars:
		var gauges := DashGauges.new(canvas, spec.cockpit, 7.0)
		gauges.read(Fixtures.car(spec.id), false)
		canvas.gauges.append(gauges)
	add_child_autofree(canvas)
	await wait_process_frames(2)
	assert_eq(canvas.gauges.size(), 33)


func test_readings_are_shares_of_the_dial() -> void:
	var canvas: Canvas = autofree(Canvas.new())
	var car: CarState = Fixtures.car("miata")
	var gauges := DashGauges.new(canvas, car.spec.cockpit, 7.0)
	car.rpm = 0.0
	gauges.read(car, false)
	assert_eq(gauges._rev_share, 0.0)
	car.rpm = car.spec.redline
	gauges.read(car, false)
	assert_almost_eq(gauges._rev_share, DashGauges.RED_FROM, 0.06)


func test_performance_of_reading() -> void:
	var canvas: Canvas = autofree(Canvas.new())
	var car: CarState = Fixtures.car("miata")
	var gauges := DashGauges.new(canvas, car.spec.cockpit, 7.0)
	var work: Callable = func() -> void:
		for _number: int in 1000:
			gauges.read(car, false)
	assert_lt(Fixtures.time_ms(work), 20.0, "a thousand frames")


class Canvas:
	extends Node2D
	var gauges: Array[DashGauges] = []

	func _draw() -> void:
		for one: DashGauges in gauges:
			one.draw_set(Vector2(200.0, 200.0))
