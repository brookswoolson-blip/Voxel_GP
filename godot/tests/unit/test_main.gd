extends GutTest
## Checks the whole game: from the title picture through a race and back.

const TRACK = "lime"
var _main: Main


func before_each() -> void:
	DirAccess.remove_absolute("user://test_main.cfg")
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	_main._settings = GameSettings.new("user://test_main.cfg")
	_main._settings.track = TRACK
	_main._settings.car = "miata"
	_main._settings.opponents = 1
	_main._loader.library = Fixtures.library()
	add_child_autofree(_main)


func after_all() -> void:
	DirAccess.remove_absolute("user://test_main.cfg")
	AudioServer.set_bus_mute(0, false)


func test_from_the_title_to_a_race_and_back() -> void:
	assert_eq(_main.stage, Main.Stage.SPLASH)
	await _start_race()
	assert_eq(_main.stage, Main.Stage.RACING)
	assert_false(_main._menu.visible)
	_press(&"open_menu")
	assert_eq(_main.stage, Main.Stage.MENU)
	assert_true(_main._menu.visible)
	assert_null(_main._race)


func test_pausing_and_going_on() -> void:
	await _start_race()
	_press(&"pause_race")
	assert_eq(_main.stage, Main.Stage.PAUSED)
	assert_eq(_main._menu._title.text, "Paused")
	var time: float = _main._race.session.countdown
	await wait_physics_frames(5)
	assert_eq(_main._race.session.countdown, time)
	_press(&"pause_race")
	assert_eq(_main.stage, Main.Stage.RACING)
	await wait_physics_frames(5)
	assert_lt(_main._race.session.countdown, time)


func test_restarting() -> void:
	await _start_race()
	var first: RaceSession = _main._race.session
	_press(&"restart_race")
	assert_eq(_main.stage, Main.Stage.RACING)
	assert_ne(_main._race.session, first)
	assert_eq(_main._race.session.circuit, first.circuit)


func test_the_flag_opens_the_menu_over_the_race() -> void:
	await _start_race()
	_main._race.race_over.emit()
	assert_eq(_main.stage, Main.Stage.MENU)
	assert_not_null(_main._race, "the car drives on behind the menu")
	assert_true(_main._menu._result.visible)
	assert_eq(_main._menu._start.text, "Race again")


func test_changing_the_setup_while_paused_needs_a_new_race() -> void:
	await _start_race()
	_press(&"pause_race")
	_main._menu.setup_changed.emit()
	assert_eq(_main.stage, Main.Stage.MENU)
	assert_eq(_main._menu._start.text, "Start race")


func test_mute() -> void:
	_press(&"mute_sound")
	assert_true(AudioServer.is_bus_mute(0))
	_press(&"mute_sound")
	assert_false(AudioServer.is_bus_mute(0))


func test_performance_of_restarting() -> void:
	await _start_race()
	assert_lt(Fixtures.time_ms(_press.bind(&"restart_race")), 250.0, "back on the grid")


func _start_race() -> void:
	if _main.stage == Main.Stage.SPLASH:
		_main._splash.dismissed.emit()
	_main._menu.start_pressed.emit()
	await wait_until(func() -> bool: return _main.stage == Main.Stage.RACING, 30.0)


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_main._unhandled_input(event)
