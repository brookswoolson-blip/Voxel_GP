class_name TownBuilder
extends RefCounted
## Fills the land well away from the track with blocks of flats, as around Interlagos.

const BLOCK = 40
const BUILDING = 30.0
const CLEAR_DISTANCE = 135.0
const CHANCE = 0.62
const STOREY = 5.0
const SIGHT = 1000.0

var _circuit: Circuit
var _ground_map: GroundMap
var _walls: Array
var _boxes := BoxField.new()


## Takes the circuit, the map of the ground and the walls to choose from.
func _init(circuit: Circuit, ground_map: GroundMap, walls: Array) -> void:
	_circuit = circuit
	_ground_map = ground_map
	_walls = walls


## Build every block; returns the buildings.
func build() -> BoxField:
	for row: int in int(GroundGrid.MAP_SIZE) / BLOCK:
		for column: int in int(GroundGrid.MAP_SIZE) / BLOCK:
			var share: float = MathUtils.hash_cell(column + 11, row + 5)
			if share < CHANCE:
				_add_block(column, row, share)
	return _boxes


## One block: a paved lot with a building in the middle.
func _add_block(column: int, row: int, share: float) -> void:
	var corner := Vector2(column, row) * BLOCK - Vector2.ONE * GroundGrid.MAP_SIZE / 2.0
	var middle: Vector2 = corner + Vector2.ONE * BLOCK / 2.0
	if _circuit.ground.distance_at(middle) < CLEAR_DISTANCE:
		return
	_ground_map.fill(Rect2(corner, Vector2.ONE * BLOCK), GroundMap.Kind.LOT)
	var storeys: int = int(MathUtils.hash_cell(row + 3, column + 9) * 7.0)
	var height: float = 7.0 + storeys * STOREY
	var colour: Color = JsonFile.to_colour(_walls[int(share * 8.0) % _walls.size()])
	var base: Vector3 = MathUtils.to_world(
			middle, _circuit.ground.height_at(middle) - 6.0
	)
	_boxes.add(base, Vector3(BUILDING, height + 6.0, BUILDING), colour)
