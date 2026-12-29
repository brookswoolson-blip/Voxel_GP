extends GutTest
## Checks that the form shows and changes the settings.

var _settings: GameSettings
var _form: SetupForm


func before_each() -> void:
	_settings = GameSettings.new("user://test_form.cfg")
	_settings.laps = 9
	_form = add_child_autofree(SetupForm.new(_settings, Fixtures.cars()))


func test_values_in_words() -> void:
	assert_eq(SetupForm.value_text(&"difficulty", 0), GameSettings.DIFFICULTIES[0])
	assert_eq(SetupForm.value_text(&"laps", 9), "9")


func test_the_car_list_has_every_paint() -> void:
	var expected: int = 0
	for spec: CarSpec in Fixtures.cars().cars:
		expected += spec.paint_names.size()
	var list: OptionButton = _lists()[0]
	assert_eq(list.item_count, expected)
	assert_string_contains(list.get_item_text(list.selected), "Fiero V8")
	list.item_selected.emit(0)
	assert_eq(_settings.car, Fixtures.cars().cars[0].id)


func test_sliders_change_the_settings() -> void:
	watch_signals(_form)
	var sliders: Array[Node] = _form.find_children("*", "HSlider", true, false)
	assert_eq((sliders[2] as HSlider).value, 9.0)
	(sliders[2] as HSlider).value = 12.0
	assert_eq(_settings.laps, 12)
	assert_signal_emitted(_form, "changed")


func test_handling_waits_for_a_controller() -> void:
	var handling: OptionButton = _lists()[2]
	assert_true(handling.disabled)
	_lists()[1].item_selected.emit(1)
	assert_true(_settings.gamepad)
	assert_false(handling.disabled)
	handling.item_selected.emit(2)
	assert_eq(_settings.active_handling(), "sim")


func test_performance_of_building() -> void:
	var work: Callable = func() -> void:
		SetupForm.new(_settings, Fixtures.cars()).free()
	assert_lt(Fixtures.time_ms(work), 60.0, "the whole form")


func _lists() -> Array[OptionButton]:
	var lists: Array[OptionButton] = []
	lists.assign(_form.find_children("*", "OptionButton", true, false))
	return lists
