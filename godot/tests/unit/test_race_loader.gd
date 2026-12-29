extends GutTest
## Checks getting a race ready in the background.

var _loader: RaceLoader


func before_each() -> void:
	_loader = RaceLoader.new()
	_loader.library = Fixtures.library()


func after_each() -> void:
	_loader.free_world()


func test_everything_is_ready_and_kept() -> void:
	_load("lime", "arcade")
	assert_eq(_loader.circuit.definition.id, "lime")
	assert_eq(_loader.guide.handling.id, "arcade")
	var world: Node3D = _loader.world
	assert_not_null(world)
	_load("lime", "sim")
	assert_eq(_loader.world, world, "the scenery stays")
	assert_eq(_loader.guide.handling.id, "sim", "the drivers learn the new handling")
	_load("iowa", "sim")
	assert_ne(_loader.world, world)
	assert_eq(_loader.guide.path, _loader.circuit.path)


func test_it_works_in_the_background() -> void:
	var miata: CarSpec = Fixtures.cars().find("miata")
	var track: TrackDefinition = Fixtures.tracks().find("lime")
	_loader.start(track, HandlingModel.load_model("arcade"), [miata])
	assert_false(_loader.is_ready())
	await wait_until(_loader.is_ready, 20.0)
	assert_true(_loader.is_ready())
	assert_ne(_loader.stage(), "")


func test_performance_of_racing_again() -> void:
	_load("lime", "arcade")
	assert_lt(Fixtures.time_ms(_load.bind("lime", "arcade")), 30.0, "nothing to build")


func _load(track_id: String, mode: String) -> void:
	var miata: CarSpec = Fixtures.cars().find("miata")
	_loader.start(
			Fixtures.tracks().find(track_id), HandlingModel.load_model(mode), [miata]
	)
	_loader.finish()
