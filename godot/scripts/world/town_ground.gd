class_name TownGround
extends RefCounted
## Paints the ground of a real town: parks, yards, streets with sidewalks, and the river.

const SIDEWALK = 3.0
## Bare ground shown round every building.
const YARD = 2.0

var _path: TrackPath
var _map: GroundMap


## Takes the circuit's path, which knows the layout's place on the map, and the map to paint.
func _init(path: TrackPath, ground_map: GroundMap) -> void:
	_path = path
	_map = ground_map


## Paint everything in a town's file.
func lay(town: Dictionary) -> void:
	for park: Array in town["parks"]:
		_map.fill_outline(_to_map(park), GroundMap.Kind.PARK)
	for building: Dictionary in town["buildings"]:
		for yard: PackedVector2Array in Geometry2D.offset_polygon(
				_to_map(building["outline"]), YARD
		):
			_map.fill_outline(yard, GroundMap.Kind.PAVEMENT)
	for street: Dictionary in town["streets"]:
		_lay_street(street, SIDEWALK, GroundMap.Kind.PAVEMENT)
	for street: Dictionary in town["streets"]:
		_lay_street(street, 0.0, GroundMap.Kind.TARMAC)
	_map.fill_outline(_to_map(town["river"]), GroundMap.Kind.WATER)


## A street along its line, made wider by a margin on both sides.
func _lay_street(street: Dictionary, margin: float, kind: GroundMap.Kind) -> void:
	var half: float = float(street["width"]) / 2.0 + margin
	var line: PackedVector2Array = _to_map(street["line"])
	for index: int in line.size() - 1:
		var along: Vector2 = line[index].direction_to(line[index + 1]) * half
		var across: Vector2 = along.orthogonal()
		# Each piece reaches a little past its ends, so that bends have no gaps.
		var start: Vector2 = line[index] - along * 0.4
		var end: Vector2 = line[index + 1] + along * 0.4
		_map.fill_outline(
				[start - across, end - across, end + across, start + across], kind
		)


## Layout places as positions on the map.
func _to_map(places: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for place: Array in places:
		points.append(_path.from_layout(Vector2(place[0], place[1])))
	return points
