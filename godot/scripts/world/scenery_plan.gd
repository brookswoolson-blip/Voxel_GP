class_name SceneryPlan
extends RefCounted
## What is known about the surroundings of a few circuits: streets, rivers, beaches and towers,
## in the circuit's own layout coordinates (x east, y north). Other circuits have an empty plan.

const FOLDER = "res://data/scenery"
const STREET_WIDTH = 14.0
const SIDEWALK_WIDTH = 20.0

var data: Dictionary = {}
## A real town's streets, river and plain buildings, where they are known.
var town: Dictionary = {}

var _path: TrackPath
var _landmarks: Array = []
var _origin: MapOrigin


## Reads the plan of a circuit, if there is one.
func _init(path: TrackPath) -> void:
	_path = path
	data = _read("")
	town = _read("_town")
	_landmarks = _read("_places").get("landmarks", [])
	if not town.is_empty():
		_origin = MapOrigin.new(town["origin"])


## Whether there is anything special here.
func is_empty() -> bool:
	return data.is_empty()


## The real buildings there are models of.
func landmarks() -> Array:
	return _landmarks


## The middle of a building on the map, given by latitude and longitude.
func centre_of(building: Dictionary) -> Vector2:
	return _path.from_layout(
			_origin.locate(building["latitude"], building["longitude"])
	)


## A rectangle given by two opposite layout corners, as a rectangle on the map.
func to_map(from_x: float, from_y: float, to_x: float, to_y: float) -> Rect2:
	var corner: Vector2 = _path.from_layout(Vector2(from_x, from_y))
	return Rect2(corner, Vector2.ZERO).expand(_path.from_layout(Vector2(to_x, to_y)))


## Paint the ground and lower the land under water and beaches.
func lay_ground(ground_map: GroundMap, field: HeightField) -> void:
	for area: Dictionary in data.get("areas", []):
		if area["cover"] == "streets":
			_lay_streets(ground_map, SIDEWALK_WIDTH, GroundMap.Kind.PAVEMENT)
			_lay_streets(ground_map, STREET_WIDTH, GroundMap.Kind.TARMAC)
			continue
		var corners: Array = area["area"]
		var place: Rect2 = to_map(corners[0], corners[1], corners[2], corners[3])
		ground_map.fill(place, _cover(area))
		if area.has("drop"):
			field.lower(place, area["drop"])
	for lane: Dictionary in data.get("lanes", []):
		_lay_lane(ground_map, lane)
	if not town.is_empty():
		TownGround.new(_path, ground_map).lay(town)


## One of the circuit's scenery files, or nothing if it has none of that kind.
func _read(ending: String) -> Dictionary:
	var file: String = FOLDER.path_join(_path.definition.id + ending + ".json")
	return JsonFile.read(file) if FileAccess.file_exists(file) else {}


## Streets across the whole map in both directions.
func _lay_streets(ground_map: GroundMap, width: float, kind: GroundMap.Kind) -> void:
	var far: float = GroundGrid.MAP_SIZE * 2.0
	for x: float in data["streets_x"]:
		ground_map.fill(to_map(x - width / 2.0, -far, x + width / 2.0, far), kind)
	for y: float in data["streets_y"]:
		ground_map.fill(to_map(-far, y - width / 2.0, far, y + width / 2.0), kind)


## A straight lane at any angle, painted metre by metre.
func _lay_lane(ground_map: GroundMap, lane: Dictionary) -> void:
	var from: Vector2 = _path.from_layout(Vector2(lane["from"][0], lane["from"][1]))
	var to: Vector2 = _path.from_layout(Vector2(lane["to"][0], lane["to"][1]))
	var along: Vector2 = from.direction_to(to)
	var across: Vector2 = along.orthogonal()
	var half: float = lane["width"] / 2.0
	for step: int in int(from.distance_to(to) / 0.7):
		var middle: Vector2 = from + along * step * 0.7
		for side: int in range(-int(half / 0.7), int(half / 0.7) + 1):
			ground_map.paint(middle + across * side * 0.7, _cover(lane))


## The kind of ground named in a piece of data.
func _cover(piece: Dictionary) -> GroundMap.Kind:
	return GroundMap.Kind[piece["cover"].to_upper()]
