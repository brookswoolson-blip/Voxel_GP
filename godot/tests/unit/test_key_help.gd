extends GutTest
## Checks the explanation of the keys.


func test_keyboard_and_controller() -> void:
	var help: KeyHelp = add_child_autofree(KeyHelp.new())
	help.show_for(false)
	assert_eq(help.get_child_count(), KeyHelp.KEYBOARD.size() * 2)
	assert_eq((help.get_child(1) as Label).text, "Accelerate")
	help.show_for(true)
	assert_eq(help.get_child_count(), KeyHelp.CONTROLLER.size() * 2)
	assert_eq((help.get_child(1) as Label).text, "Accelerate (analog)")


func test_performance_of_switching() -> void:
	var help: KeyHelp = add_child_autofree(KeyHelp.new())
	assert_lt(Fixtures.time_ms(help.show_for.bind(true)), 10.0, "one switch")
