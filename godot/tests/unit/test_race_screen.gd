extends GutTest
## Checks a race on the screen: views, pausing and best laps.

var _settings: GameSettings
var _race: RaceSession
var _screen: RaceScreen


func before_each() -> void:
	InputBindings.register()
	_settings = GameSettings.new("user://test_screen.cfg")
	_race = Fixtures.session("lime", "arcade", 1, 3, "miata")
	_screen = add_child_autofree(RaceScreen.new(_race, Fixtures.library(), _settings))


func test_the_race_runs_by_itself() -> void:
	var before: float = _race.race_time
	await wait_physics_frames(10)
	assert_gt(_race.race_time, before)


func test_pausing_stops_it() -> void:
	_screen.set_running(false)
	var before: float = _race.race_time
	await wait_physics_frames(10)
	assert_eq(_race.race_time, before)


func test_changing_the_view_is_remembered() -> void:
	assert_false(_screen.is_cockpit())
	_screen.change_view()
	assert_true(_screen.is_cockpit())
	assert_true(_settings.cockpit_view)


func test_the_right_stick_reaches_the_camera() -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_RIGHT_X
	motion.axis_value = 1.0
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	_screen.is_gamepad = true
	_screen._physics_process(1.0 / 120.0)
	assert_gt(_screen._view.camera.look_stick.x, 0.9)
	var release := motion.duplicate() as InputEventJoypadMotion
	release.axis_value = 0.0
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	_screen._physics_process(1.0 / 120.0)
	assert_eq(_screen._view.camera.look_stick, Vector2.ZERO)


func test_a_finished_lap_can_be_the_best() -> void:
	_race.timer.lap = 1
	_race.timer.lap_time = 55.0
	_race.timer._covered = _race.circuit.path.count
	_race.player.stand_at(
			_race.circuit.path.points[-2],
			_race.circuit.path.headings[-2],
			_race.circuit.path.count - 2
	)
	_race.player.speed = 40.0
	for _tick: int in 30:
		_screen._physics_process(1.0 / 120.0)
	assert_almost_eq(_settings.best_lap("lime"), 55.0, 0.3)
	DirAccess.remove_absolute("user://test_screen.cfg")


func test_the_end_is_passed_on() -> void:
	watch_signals(_screen)
	_race.finished.emit()
	assert_signal_emitted(_screen, "race_over")


func test_performance_of_a_frame() -> void:
	var work: Callable = func() -> void:
		for _frame: int in 30:
			_screen._physics_process(1.0 / 120.0)
			_screen._process(1.0 / 60.0)
	assert_lt(Fixtures.time_ms(work) / 30.0, 5.0, "one frame of two cars")
