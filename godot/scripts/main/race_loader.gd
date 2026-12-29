class_name RaceLoader
extends RefCounted
## Gets a race ready in the background: circuit, scenery, racing line and car models. What
## hasn't changed since the last race is kept.

var circuit: Circuit
var guide: DriverGuide
var world: Node3D
var library := CarModelLibrary.new()

var _thread: Thread
var _builder: WorldBuilder
var _stage: String = ""


## Start getting ready. Follow with is_ready and stage.
func start(
		track: TrackDefinition, handling: HandlingModel, cars: Array[CarSpec]
) -> void:
	finish()
	_thread = Thread.new()
	_thread.start(_load.bind(track, handling, cars))


## Whether everything is done.
func is_ready() -> bool:
	return _thread == null or not _thread.is_alive()


## What is being built at the moment.
func stage() -> String:
	return _builder.stage if _builder != null else _stage


## Wait for the work to end, if there is any.
func finish() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null


## Throw away the scenery when the game closes.
func free_world() -> void:
	finish()
	if world != null:
		world.queue_free()
		world = null


## The work itself, on its own thread.
func _load(
		track: TrackDefinition, handling: HandlingModel, cars: Array[CarSpec]
) -> void:
	_stage = "Surveying the circuit"
	var is_new_track: bool = circuit == null or circuit.definition != track
	if is_new_track:
		circuit = Circuit.new(track)
	if is_new_track or guide.handling.id != handling.id:
		_stage = "Teaching the drivers"
		guide = DriverGuide.new(circuit.path, handling)
	if is_new_track:
		if world != null:
			world.queue_free()
		_builder = WorldBuilder.new(circuit, RacingLine.from_bends(circuit.path))
		world = _builder.build()
		_builder = null
	_stage = "Building the cars"
	library.prepare(cars)
