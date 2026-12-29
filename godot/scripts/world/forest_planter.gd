class_name ForestPlanter
extends RefCounted
## Plants trees on open grass: woods where a slow wave over the map is high, single trees
## elsewhere, and none near the track.

const CLEAR_DISTANCE = 46.0
const SIGHT = 900.0
## Land further from the track than this is never seen.
const FARTHEST = 700.0
const PATCH = 48
const TREE = 3
const OAK = 6
const ROOT_DEPTH = 1.5

var _circuit: Circuit
var _ground_map: GroundMap
var _dense: float
var _sparse: float
var _forest_above: float
var _height_from: float
var _height_range: float
var _tree_colour: Color
var _has_oaks: bool
var _boxes := BoxField.new()


## How wooded a place on the map is, from about -3 to 3.
static func woodedness(x: float, y: float) -> float:
	return sin(x * 0.013) + sin(y * 0.011 + 2.0) + sin((x - y) * 0.0071 + 1.0)


## Takes the circuit and the map that says where grass is.
func _init(circuit: Circuit, ground_map: GroundMap) -> void:
	_circuit = circuit
	_ground_map = ground_map
	var theme: Dictionary = circuit.theme
	_dense = theme["dense"]
	_sparse = theme["sparse"]
	_forest_above = theme["forest_above"]
	_height_from = theme["tree_height"][0]
	_height_range = theme["tree_height"][1]
	_tree_colour = JsonFile.to_colour(theme["tree"])
	_has_oaks = theme["oaks"]


## Plant everything; returns the boxes the trees are made of.
func plant() -> BoxField:
	if _dense <= 0.0 and _sparse <= 0.0:
		return _boxes
	for row: int in range(0, int(GroundGrid.MAP_SIZE), PATCH):
		for column: int in range(0, int(GroundGrid.MAP_SIZE), PATCH):
			var middle: Vector2 = _to_position(column + PATCH / 2, row + PATCH / 2)
			if _circuit.ground.distance_at(middle) < FARTHEST:
				_plant_patch(column, row)
	return _boxes


## Plant one square patch.
func _plant_patch(column: int, row: int) -> void:
	var size: int = OAK if _has_oaks else TREE
	for y: int in range(row, row + PATCH, size):
		for x: int in range(column, column + PATCH, size):
			var is_wood: bool = woodedness(x, y) > _forest_above
			if (
					MathUtils.hash_cell(x / size, y / size)
					< (_dense if is_wood else _sparse)
			):
				_plant_tree(x, y, size)


## Plant one tree if its place is open grass away from the track.
func _plant_tree(x: int, y: int, size: int) -> void:
	var position: Vector2 = _to_position(x + size / 2.0, y + size / 2.0)
	if _circuit.ground.distance_at(position) < CLEAR_DISTANCE:
		return
	if _ground_map.kind_at(position) != GroundMap.Kind.GRASS:
		return
	var chance: float = MathUtils.hash_cell(y / size, x / size)
	var height: float = _height_from + chance * _height_range
	var ground: float = _circuit.ground.height_at(position) - ROOT_DEPTH
	var tint: float = MathUtils.hash_cell(x / size + 7, y / size + 3)
	var colour: Color = _tree_colour + Color(tint * 0.07, tint * 0.14, tint * 0.04)
	var base: Vector3 = MathUtils.to_world(position, ground)
	if _has_oaks:
		_add_oak(base, height + ROOT_DEPTH, colour)
	else:
		_boxes.add(base, Vector3(TREE, height + ROOT_DEPTH, TREE), colour)


## An oak: a trunk and a wide crown in three steps.
func _add_oak(base: Vector3, height: float, colour: Color) -> void:
	_boxes.add(base, Vector3(0.8, height * 0.5, 0.8), Color(0.3, 0.22, 0.16))
	_boxes.add(
			base + Vector3.UP * height * 0.35, Vector3(5.0, height * 0.35, 5.0), colour
	)
	_boxes.add(
			base + Vector3.UP * height * 0.5, Vector3(3.6, height * 0.4, 3.6), colour
	)
	_boxes.add(
			base + Vector3.UP * height * 0.6, Vector3(2.0, height * 0.42, 2.0), colour
	)


## Map coordinates counted from the corner as a position from the middle.
func _to_position(x: float, y: float) -> Vector2:
	return Vector2(x, y) - Vector2.ONE * GroundGrid.MAP_SIZE / 2.0
