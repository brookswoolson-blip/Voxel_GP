class_name Fixtures
extends RefCounted
## Circuits, cars and reference figures that several unit tests share. Each is built only once.

const REFERENCE_FOLDER = "res://tests/reference"

static var _circuits: Dictionary[String, Circuit] = {}
static var _references: Dictionary[String, Variant] = {}
static var _tracks: TrackCatalog
static var _cars: CarCatalog


## Every circuit.
static func tracks() -> TrackCatalog:
	if _tracks == null:
		_tracks = TrackCatalog.new()
	return _tracks


## Every car.
static func cars() -> CarCatalog:
	if _cars == null:
		_cars = CarCatalog.new()
	return _cars


## A circuit that is ready to drive on.
static func circuit(track_id: String) -> Circuit:
	if not _circuits.has(track_id):
		_circuits[track_id] = Circuit.new(tracks().find(track_id))
	return _circuits[track_id]


## A car in its first paint.
static func car(car_id: String, is_player: bool = false) -> CarState:
	return CarState.new(CarEntry.new(cars().find(car_id), 0), is_player)


## Figures written down from the original game.
static func original(file_name: String) -> Variant:
	if not _references.has(file_name):
		var text: String = FileAccess.get_file_as_string(
				REFERENCE_FOLDER.path_join(file_name)
		)
		_references[file_name] = JSON.parse_string(text)
	return _references[file_name]


## How long some work takes in milliseconds, the best of a few tries.
static func time_ms(work: Callable, tries: int = 3) -> float:
	var best: float = INF
	for _try: int in tries:
		var start: int = Time.get_ticks_usec()
		work.call()
		best = minf(best, (Time.get_ticks_usec() - start) / 1000.0)
	return best
