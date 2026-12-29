class_name Main
extends Node
## The whole game: title picture, menu, loading, racing, pausing, and back to the menu.

enum Stage {
	SPLASH,
	MENU,
	LOADING,
	RACING,
	PAUSED,
}

var stage: Stage = Stage.SPLASH

var _settings := GameSettings.new()
var _tracks := TrackCatalog.new()
var _cars := CarCatalog.new()
var _loader := RaceLoader.new()
var _mine: CarEntry
var _opponents: Array[CarEntry] = []
var _race: RaceScreen
var _menu: MenuScreen
var _splash := SplashScreen.new()
var _music := MusicPlayer.new()
var _menu_layer := CanvasLayer.new()


## Opens the title picture over the menu.
func _ready() -> void:
	InputBindings.register()
	_settings.load_saved()
	_menu = MenuScreen.new(_settings, _tracks, _cars)
	_menu_layer.layer = 10
	add_child(_menu_layer)
	_menu_layer.add_child(_menu)
	_menu_layer.add_child(_splash)
	add_child(_music)
	_menu.start_pressed.connect(_on_start_pressed)
	_menu.setup_changed.connect(_on_setup_changed)
	_splash.dismissed.connect(_on_splash_dismissed)
	_music.song_changed.connect(_on_song_changed)
	_menu.open("Voxel Grand Prix", "", "Start race", false)


## While loading, says how far it is and starts the race when it is done.
func _process(_delta: float) -> void:
	if stage != Stage.LOADING:
		return
	if _loader.is_ready():
		_loader.finish()
		_begin_race()
	else:
		_menu.set_busy(_loader.stage())


## Frees the scenery, which may not be part of the scene at this moment.
func _exit_tree() -> void:
	_loader.free_world()


## Handles the keys that work outside the menu's own controls.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"mute_sound"):
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	elif event.is_action_pressed(&"pause_race"):
		_toggle_pause()
	elif stage == Stage.RACING:
		if event.is_action_pressed(&"open_menu"):
			_leave_race()
		elif event.is_action_pressed(&"restart_race"):
			_begin_race()
		elif event.is_action_pressed(&"change_view"):
			_race.change_view()
	elif stage in [Stage.MENU, Stage.PAUSED]:
		if event.is_action_pressed(&"next_song"):
			_music.skip(1)
		elif event.is_action_pressed(&"previous_song"):
			_music.skip(-1)


## Pause or go on; in the menu, the same button starts.
func _toggle_pause() -> void:
	match stage:
		Stage.RACING:
			stage = Stage.PAUSED
			_race.set_running(false)
			_race.set_in_front(false)
			_menu.open("Paused", "", "Resume", true)
			_music.resume()
		Stage.PAUSED:
			_resume_race()
		Stage.MENU:
			_on_start_pressed()


## Go on with a paused race.
func _resume_race() -> void:
	stage = Stage.RACING
	_menu.visible = false
	_race.set_in_front(true)
	_race.set_running(true)
	_music.pause_music()


## Give up the race and go back to the main menu.
func _leave_race() -> void:
	_drop_race()
	stage = Stage.MENU
	_menu.open("Voxel Grand Prix", "", "Start race", false)
	_music.resume()


## Choose the field and get the circuit and the cars ready in the background.
func _prepare_race() -> void:
	_drop_race()
	_settings.save()
	stage = Stage.LOADING
	_mine = CarEntry.new(_cars.find(_settings.car), _settings.paint)
	_opponents = _cars.pick_opponents(
			_mine.spec, _mine.paint, _settings.opponents, _settings.open_class
	)
	var specs: Array[CarSpec] = [_mine.spec]
	for rival: CarEntry in _opponents:
		specs.append(rival.spec)
	var handling: HandlingModel = HandlingModel.load_model(_settings.active_handling())
	_loader.start(_tracks.find(_settings.track), handling, specs)


## Line the cars up and start the countdown.
func _begin_race() -> void:
	_drop_race()
	var session := RaceSession.new(_loader.circuit, _loader.guide, _settings.laps)
	session.weather.roll(_loader.circuit.definition.rain_chance, _settings.laps)
	session.line_up(_mine, _opponents, _settings.difficulty)
	_race = RaceScreen.new(session, _loader.library, _settings)
	_race.race_over.connect(_on_race_over)
	if not _loader.world.is_inside_tree():
		add_child(_loader.world)
	add_child(_race)
	_race.set_in_front(true)
	_menu.visible = false
	_music.pause_music()
	stage = Stage.RACING


## Take the current race off the screen. The circuit stays loaded.
func _drop_race() -> void:
	if _race != null:
		_race.set_in_front(false)
		_race.queue_free()
		_race = null
	if _loader.world != null and _loader.world.is_inside_tree():
		remove_child(_loader.world)


## The start button: start, or go on.
func _on_start_pressed() -> void:
	if stage == Stage.PAUSED:
		_resume_race()
	elif stage == Stage.MENU:
		_prepare_race()


## A change of setup means a new race rather than going on with the paused one.
func _on_setup_changed() -> void:
	if stage == Stage.PAUSED:
		stage = Stage.MENU
		_menu.set_busy("", "Start race")
	elif stage == Stage.MENU:
		_menu.set_busy("", "Start race")
	_settings.save()


## The title picture was clicked away.
func _on_splash_dismissed() -> void:
	_splash.queue_free()
	stage = Stage.MENU
	_music.resume()


## The player finished or retired. The car drives on by itself behind the menu.
func _on_race_over() -> void:
	stage = Stage.MENU
	var best: float = _settings.best_lap(_loader.circuit.definition.id)
	var result := RaceResult.new(_race.session, best)
	_race.set_in_front(false)
	_menu.open(result.title, result.text, "Race again", true)
	_music.resume()


## Another song started: say which.
func _on_song_changed(title: String) -> void:
	_menu.show_song(title)
