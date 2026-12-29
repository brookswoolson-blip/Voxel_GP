class_name RaceView
extends Node3D
## Everything to see in a race: the circuit, the sky, the cars with their effects, the camera.

var camera: RaceCamera

var _session: RaceSession
var _sky := SkyView.new()
var _views: Array[CarView] = []
var _effects: Array[CarEffects] = []


## Adds the sky, the camera and every car of a race.
func _init(session: RaceSession, library: CarModelLibrary) -> void:
	name = "RaceView"
	_session = session
	add_child(_sky)
	_sky.show_weather(session.weather)
	for car: CarState in session.cars:
		var view := CarView.new(car, library)
		var effects := CarEffects.new(car)
		view.add_child(effects)
		add_child(view)
		_views.append(view)
		_effects.append(effects)
	camera = RaceCamera.new(session.circuit.surface)
	add_child(camera)
	session.events.car_dented.connect(_on_car_dented)


## Show the race as it stands now. Called once per physics tick; the engine smooths between.
func follow(delta: float) -> void:
	_sky.follow(_session.weather, delta)
	camera.follow(_session.player, delta)
	for number: int in _views.size():
		_views[number].follow()
		_effects[number].follow(_session.weather.wetness)
		if _views[number].car.is_player:
			_views[number].set_body_visible(not camera.is_cockpit)


## Put everything straight in its place, without smoothing from where it was.
func settle() -> void:
	camera.jump()
	follow(0.0)
	for view: CarView in _views:
		view.reset_physics_interpolation()


## Reshape a car that has been hit.
func _on_car_dented(car: CarState) -> void:
	for view: CarView in _views:
		if view.car == car:
			view.update_dents()
