class_name RaceScreen
extends Node3D
## A race being driven: it runs the simulation and passes the result to the pictures, the
## display and the sound.

signal race_over

var session: RaceSession
var is_gamepad: bool = false

var _settings: GameSettings
var _view: RaceView
var _hud: RaceHud
var _audio: RaceAudio
var _recorder: DriveRecorder


## Puts together the picture, the display and the sound of a race.
func _init(race: RaceSession, library: CarModelLibrary, settings: GameSettings) -> void:
	name = "RaceScreen"
	session = race
	_settings = settings
	is_gamepad = settings.gamepad
	_view = RaceView.new(race, library)
	_view.camera.is_cockpit = settings.cockpit_view
	_hud = RaceHud.new(race, settings.metric)
	_audio = RaceAudio.new(race)
	for part: Node in [_view, _hud, _audio]:
		add_child(part)
	race.finished.connect(race_over.emit)
	if OS.has_feature("drive_log"):
		_recorder = DriveRecorder.new(OS.get_executable_path().get_base_dir())


## Goes straight to the first view.
func _ready() -> void:
	_view.camera.make_current()
	_view.settle()


## Updates the display and the sound once per picture.
func _process(delta: float) -> void:
	_hud.follow(_settings.best_lap(session.circuit.definition.id), is_cockpit(), delta)
	_audio.follow(_view.camera.global_transform, delta)


## Moves the race on by one tick.
func _physics_process(delta: float) -> void:
	var lap_before: int = session.timer.lap
	var input: DriverInput = InputBindings.read_driver(is_gamepad)
	session.update(input, delta)
	_view.follow(delta)
	if _recorder != null:
		_recorder.record(session, input, -_view.camera.rotation.y, delta)
	if session.timer.lap > lap_before and session.timer.last_lap >= 0.0:
		_offer_best_lap(session.timer.last_lap)


## Whether the driver's view is showing.
func is_cockpit() -> bool:
	return _view.camera.is_cockpit


## Switch between the two views.
func change_view() -> void:
	_view.camera.is_cockpit = not _view.camera.is_cockpit
	_settings.cockpit_view = _view.camera.is_cockpit
	_view.settle()


## Freeze or go on. The display and the engines stop as well.
func set_running(running: bool) -> void:
	process_mode = PROCESS_MODE_INHERIT if running else PROCESS_MODE_DISABLED


## Show the race display and play the sounds, or leave only the picture behind a menu.
func set_in_front(in_front: bool) -> void:
	_hud.visible = in_front
	_audio.set_silent(not in_front)


## Keep a lap time if it is the best so far.
func _offer_best_lap(seconds: float) -> void:
	if _settings.offer_best_lap(session.circuit.definition.id, seconds):
		_settings.save()
		session.events.post_note("Best lap  " + Units.lap_time(seconds), 0)
