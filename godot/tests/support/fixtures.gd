class_name Fixtures
extends RefCounted
## Circuits, cars and reference figures that several unit tests share. Each is built only once.

const REFERENCE_FOLDER = "res://tests/reference"

static var _circuits: Dictionary[String, Circuit] = {}
static var _guides: Dictionary[String, DriverGuide] = {}
static var _references: Dictionary[String, Variant] = {}
static var _tracks: TrackCatalog
static var _cars: CarCatalog
static var _library: CarModelLibrary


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


## A car on its way at a place on a circuit.
static func car_on(
		car_id: String, track: Circuit, index: int, side: float, speed: float
) -> CarState:
	var placed: CarState = car(car_id)
	placed.index = index
	placed.position = track.path.point_beside(index, side)
	placed.heading = track.path.headings[index]
	placed.speed = speed
	return placed


## What CPU drivers know about a circuit with one way of handling.
static func guide(track_id: String, mode: String) -> DriverGuide:
	var key: String = track_id + " " + mode
	if not _guides.has(key):
		_guides[key] = DriverGuide.new(
				circuit(track_id).path, HandlingModel.load_model(mode)
		)
	return _guides[key]


## A race that is under way, in dry weather, for the player and some opponents in the same car.
static func session(
		track_id: String,
		mode: String,
		opponents: int = 0,
		laps: int = 3,
		car_id: String = "fiero_v8"
) -> RaceSession:
	var race := RaceSession.new(circuit(track_id), guide(track_id, mode), laps)
	var entry := CarEntry.new(cars().find(car_id), 0)
	var rivals: Array[CarEntry] = []
	for _number: int in opponents:
		rivals.append(entry)
	race.line_up(entry, rivals, 2)
	while not race.is_racing:
		race.update(DriverInput.new(), 1.0 / 120.0)
	return race


## The shapes of a few cars.
static func library() -> CarModelLibrary:
	if _library == null:
		_library = CarModelLibrary.new()
		_library.prepare([cars().find("miata"), cars().find("fiero_v8")])
	return _library
