extends GutTest
## Checks choosing a circuit.

var _settings: GameSettings
var _picker: TrackPicker


func before_each() -> void:
	_settings = GameSettings.new("user://test_picker.cfg")
	_picker = add_child_autofree(TrackPicker.new(Fixtures.tracks(), _settings))
	_picker.show_track(Fixtures.tracks().find("ra"))


func test_facts_are_shown() -> void:
	var text: String = _all_text()
	for part: String in ["Road America", "4.048 mi", "No best lap yet", "of 16"]:
		assert_string_contains(text, part)


func test_best_lap_and_units() -> void:
	_settings.offer_best_lap("ra", 130.5)
	_settings.metric = true
	_picker.refresh()
	assert_string_contains(_all_text(), "Best lap 2:10.500")
	assert_string_contains(_all_text(), "6.515 km")


func test_arrows_go_round() -> void:
	watch_signals(_picker)
	var tracks: TrackCatalog = Fixtures.tracks()
	_picker.step(1)
	var next: TrackDefinition = tracks.neighbour(tracks.find("ra"), 1)
	assert_signal_emitted_with_parameters(_picker, "track_chosen", [next])
	assert_string_contains(_all_text(), next.title)


func test_performance_of_every_circuit() -> void:
	var work: Callable = func() -> void:
		for _number: int in 16:
			_picker.step(1)
	assert_lt(Fixtures.time_ms(work, 1), 6000.0, "the first look at each")
	assert_lt(Fixtures.time_ms(work), 60.0, "looking again")


func _all_text() -> String:
	var text: String = ""
	for label: Label in _picker.find_children("*", "Label", true, false):
		text += label.text + "\n"
	return text
