extends GutTest
## Checks the menu as a whole.

var _settings: GameSettings
var _menu: MenuScreen


func before_each() -> void:
	InputBindings.register()
	_settings = GameSettings.new("user://test_menu.cfg")
	_menu = add_child_autofree(
			MenuScreen.new(_settings, Fixtures.tracks(), Fixtures.cars())
	)


func test_results_replace_the_introduction() -> void:
	_menu.open("You won!", "First of 5", "Race again", true)
	assert_eq(_menu._title.text, "You won!")
	assert_true(_menu._result.visible)
	assert_false(_menu._intro.visible)
	assert_false(_menu._backdrop.visible, "the race shows behind the menu")
	_menu.open("Voxel Grand Prix", "", "Start race", false)
	assert_false(_menu._result.visible)
	assert_true(_menu._backdrop.visible)


func test_start_button() -> void:
	watch_signals(_menu)
	_menu.open("Voxel Grand Prix", "", "Start race", false)
	_menu._start.pressed.emit()
	assert_signal_emitted(_menu, "start_pressed")
	_menu.set_busy("Building the cars")
	assert_true(_menu._start.disabled)
	assert_eq(_menu._start.text, "Building the cars…")
	_menu.set_busy("", "Start race")
	assert_false(_menu._start.disabled)


func test_paging_changes_the_circuit() -> void:
	var press := InputEventAction.new()
	press.action = &"next_track"
	press.pressed = true
	_menu._unhandled_input(press)
	var tracks: TrackCatalog = Fixtures.tracks()
	assert_eq(_settings.track, tracks.neighbour(tracks.find("ra"), 1).id)


func test_it_fits_the_window() -> void:
	_menu.open("Voxel Grand Prix", "", "Start race", false)
	await wait_process_frames(2)
	for track: TrackDefinition in Fixtures.tracks().tracks:
		_menu._picker.show_track(track)
		await wait_process_frames(2)
		var card: Control = _menu.get_child(1).get_child(0)
		assert_lte(card.size.y, 720.0, track.id)


func test_performance_of_opening() -> void:
	var work: Callable = func() -> void: _menu.open("Paused", "", "Resume", true)
	work.call()
	assert_lt(Fixtures.time_ms(work), 15.0, "opening the menu")
