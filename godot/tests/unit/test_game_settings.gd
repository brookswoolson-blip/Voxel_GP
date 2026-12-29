extends GutTest
## Checks that choices and best laps survive a restart and bad files.

const PATH = "user://test_settings.cfg"


func after_each() -> void:
	DirAccess.remove_absolute(PATH)


func test_choices_are_kept() -> void:
	var settings := GameSettings.new(PATH)
	settings.car = "miata"
	settings.laps = 12
	settings.metric = true
	settings.offer_best_lap("ra", 130.5)
	settings.save()
	var again := GameSettings.new(PATH)
	again.load_saved()
	assert_eq(again.car, "miata")
	assert_eq(again.laps, 12)
	assert_true(again.metric)
	assert_almost_eq(again.best_lap("ra"), 130.5, 0.0001)


func test_a_first_start_has_defaults() -> void:
	var settings := GameSettings.new(PATH)
	settings.load_saved()
	assert_eq(settings.track, "ra")
	assert_eq(settings.best_lap("ra"), -1.0)


func test_impossible_values_are_put_right() -> void:
	var file := ConfigFile.new()
	file.set_value("setup", "laps", 900)
	file.set_value("setup", "opponents", -4)
	file.set_value("setup", "handling", "hovercraft")
	file.set_value("setup", "car", 17)
	file.save(PATH)
	var settings := GameSettings.new(PATH)
	settings.load_saved()
	assert_eq(settings.laps, GameSettings.MAX_LAPS)
	assert_eq(settings.opponents, 0)
	assert_eq(settings.handling, "arcade")
	assert_eq(settings.car, "fiero_v8")


func test_only_faster_laps_count() -> void:
	var settings := GameSettings.new(PATH)
	assert_true(settings.offer_best_lap("sp", 80.0))
	assert_false(settings.offer_best_lap("sp", 80.0))
	assert_true(settings.offer_best_lap("sp", 79.0))
	assert_eq(settings.best_lap("sp"), 79.0)


func test_tyre_models_need_a_controller() -> void:
	var settings := GameSettings.new(PATH)
	settings.handling = "sim"
	assert_eq(settings.active_handling(), "arcade")
	settings.gamepad = true
	assert_eq(settings.active_handling(), "sim")


func test_performance_of_saving() -> void:
	var settings := GameSettings.new(PATH)
	assert_lt(Fixtures.time_ms(settings.save), 20.0, "one save")
