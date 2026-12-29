extends GutTest
## Checks the common look of labels, panels and buttons.


func test_labels() -> void:
	var label: Label = autofree(UiStyle.label("P1", 36, true, UiStyle.GOLD))
	assert_eq(label.text, "P1")
	assert_eq(label.get_theme_font_size("font_size"), 36)
	assert_eq(label.get_theme_color("font_color"), UiStyle.GOLD)
	assert_eq(label.get_theme_font("font"), UiStyle.BOLD)


func test_panels_let_the_mouse_through() -> void:
	for panel: PanelContainer in [
		UiStyle.panel(), UiStyle.card(), UiStyle.block(UiStyle.RED, Vector2.ONE)
	]:
		assert_eq(panel.mouse_filter, Control.MOUSE_FILTER_IGNORE)
		panel.free()


func test_buttons_show_every_state() -> void:
	var button: Button = autofree(Button.new())
	UiStyle.dress_button(button, UiStyle.RED)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		assert_true(button.has_theme_stylebox_override(state), state)


func test_performance_of_labels() -> void:
	var work: Callable = func() -> void:
		for _number: int in 200:
			UiStyle.label("Lap", 14).free()
	assert_lt(Fixtures.time_ms(work), 40.0, "two hundred labels")
