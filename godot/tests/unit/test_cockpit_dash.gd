extends GutTest
## Checks that every car's cockpit can be drawn.


func test_every_car() -> void:
	for spec: CarSpec in Fixtures.cars().cars:
		var dash := CockpitDash.new(Fixtures.car(spec.id, true), false)
		add_child_autofree(dash)
		dash.set_anchors_preset(Control.PRESET_TOP_LEFT)
		dash.size = Vector2(1280.0, 720.0)
		dash.visible = true
	await wait_process_frames(2)
	pass_test("every cockpit was drawn without errors")


func test_it_lets_the_mouse_through() -> void:
	var dash: CockpitDash = autofree(
			CockpitDash.new(Fixtures.car("miata", true), false)
	)
	assert_eq(dash.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_performance_of_a_frame() -> void:
	var dash := TimedDash.new(Fixtures.car("miata", true), false)
	add_child_autofree(dash)
	dash.set_anchors_preset(Control.PRESET_TOP_LEFT)
	dash.size = Vector2(1280.0, 720.0)
	dash.visible = true
	await wait_process_frames(2)
	assert_between(dash.spent_ms, 0.0001, 6.0, "one cockpit")


class TimedDash:
	extends CockpitDash

	var spent_ms: float = 0.0

	func _draw() -> void:
		var start: int = Time.get_ticks_usec()
		super()
		spent_ms = (Time.get_ticks_usec() - start) / 1000.0
