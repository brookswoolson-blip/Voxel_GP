class_name FarmPlanter
extends RefCounted
## Lays out farmland away from the track: fields of corn in rows, other crops, and grass.

const FIELD = Vector2i(180, 140)
const TILE = 10
const CLEAR_DISTANCE = 75.0
const FARTHEST = 600.0
const SIGHT = 500.0
const CORN_BELOW = 0.55
const CROPS_BELOW = 0.8
const ROW_GAP = 3
const CORN_SIZE = Vector3(2.0, 2.5, 10.0)

var _circuit: Circuit
var _ground_map: GroundMap
var _corn: Color
var _boxes := BoxField.new()


## Takes the circuit, the map to colour in, and this season's corn colour.
func _init(circuit: Circuit, ground_map: GroundMap, corn: Color) -> void:
	_circuit = circuit
	_ground_map = ground_map
	_corn = corn


## Lay out every field; returns the corn.
func plant() -> BoxField:
	for row: int in range(0, int(GroundGrid.MAP_SIZE), TILE):
		for column: int in range(0, int(GroundGrid.MAP_SIZE), TILE):
			_plant_tile(column, row)
	return _boxes


## Sow one square of a field.
func _plant_tile(column: int, row: int) -> void:
	var corner := Vector2(column, row) - Vector2.ONE * GroundGrid.MAP_SIZE / 2.0
	var distance: float = _circuit.ground.distance_at(corner + Vector2.ONE * TILE / 2.0)
	if distance < CLEAR_DISTANCE:
		return
	var crop: float = MathUtils.hash_cell(column / FIELD.x + 7, row / FIELD.y + 3)
	if crop < CORN_BELOW:
		_ground_map.fill(Rect2(corner, Vector2.ONE * TILE), GroundMap.Kind.SOIL)
		if distance < FARTHEST:
			_add_corn(column, row)
	elif crop < CROPS_BELOW:
		_ground_map.fill(Rect2(corner, Vector2.ONE * TILE), GroundMap.Kind.FIELD)


## The rows of corn that cross one square.
func _add_corn(column: int, row: int) -> void:
	var first: int = ceili(float(column) / ROW_GAP) * ROW_GAP
	for x: int in range(first, column + TILE, ROW_GAP):
		var position: Vector2 = (
				Vector2(x + 1.0, row + TILE / 2.0) - Vector2.ONE * GroundGrid.MAP_SIZE / 2.0
		)
		var tint: float = MathUtils.hash_cell(x, row)
		var colour: Color = _corn + Color(tint * 0.07, tint * 0.09, 0.0)
		var height: float = _circuit.ground.height_at(position) - 0.2
		_boxes.add(MathUtils.to_world(position, height), CORN_SIZE, colour)
