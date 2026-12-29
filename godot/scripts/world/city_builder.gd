class_name CityBuilder
extends RefCounted
## Puts up the buildings of the street circuits: named towers, then the blocks between the
## straight streets of a beach town.

const STREET_MARGIN = 10.0
const LEAST_LOT = 20.0
const ROAD_MARGIN = 3.0

var _plan: SceneryPlan
var _circuit: Circuit
var _mesh := MeshBuilder.new()
var _wall_colours: Array[Color] = []


## Takes the circuit and the plan of its surroundings.
func _init(circuit: Circuit, plan: SceneryPlan) -> void:
	_circuit = circuit
	_plan = plan
	for channels: Array in plan.data.get("walls", []):
		_wall_colours.append(JsonFile.to_colour(channels))


## Every building as one node.
func build(material: Material, podium: Color) -> MeshInstance3D:
	for tower: Dictionary in _plan.data.get("towers", []):
		_add_tower(tower)
	var streets_x: Array = _plan.data.get("streets_x", [])
	var streets_y: Array = _plan.data.get("streets_y", [])
	for column: int in streets_x.size() - 1:
		for row: int in streets_y.size() - 1:
			var low: Vector2 = (
					Vector2(streets_x[column], streets_y[row]) + Vector2.ONE * STREET_MARGIN
			)
			var high := Vector2(streets_x[column + 1], streets_y[row + 1])
			var block := Rect2(low, high - low - Vector2.ONE * STREET_MARGIN)
			if block.size.x < LEAST_LOT or block.size.y < LEAST_LOT:
				continue
			_fill_beach_block(block, column, row, podium)
	return _mesh.build_node("Buildings", material)


## Whether a building on this part of the map would keep off the circuit.
func is_clear_of_road(place: Rect2) -> bool:
	var margin: float = _circuit.definition.half_width + ROAD_MARGIN
	var kept: Rect2 = place.grow(margin)
	for index: int in range(0, _circuit.path.count, 4):
		if kept.has_point(_circuit.path.points[index]):
			return false
	return true


## A named tower, with its own kind of top, turned to stand along its street.
func _add_tower(tower: Dictionary) -> void:
	var size := Vector3(tower["width"], tower["height"], tower["depth"])
	var corner := Vector3(-size.x / 2.0, 0.0, -size.z / 2.0)
	var shape := MeshBuilder.new()
	TowerShapes.add(
			shape, corner, size, JsonFile.to_colour(tower["wall"]), tower["top"]
	)
	var middle: Vector2 = _plan.centre_of(tower)
	var ground: float = _circuit.ground.height_at(middle)
	var turned := Basis(Vector3.UP, deg_to_rad(tower["turn"]))
	_mesh.add_mesh(shape, Transform3D(turned, MathUtils.to_world(middle, ground)))


## A plain building on a lot of the layout, if it fits.
func _add_plain(lot: Rect2, height: float, colour: Color) -> void:
	var place: Rect2 = _plan.to_map(
			lot.position.x, lot.position.y, lot.end.x, lot.end.y
	)
	if is_clear_of_road(place):
		var size := Vector3(lot.size.x, height, lot.size.y)
		TowerShapes.add(_mesh, _corner_of(place), size, colour, "flat")


## The lowest corner of a building on a part of the map, on the ground below its middle.
func _corner_of(place: Rect2) -> Vector3:
	var ground: float = _circuit.ground.height_at(place.get_center())
	return MathUtils.to_world(place.position, ground)


## A hotel tower on a podium, or a low building; more towers near the sea.
func _fill_beach_block(block: Rect2, column: int, row: int, podium: Color) -> void:
	var chance: float = MathUtils.hash_cell(column * 13 + 5, row * 7 + 1)
	if chance < 0.12:
		return
	var colour: Color = _wall_colours[int(chance * 60.0) % _wall_colours.size()]
	var tall: float = MathUtils.hash_cell(row, column)
	if chance >= (0.75 if column >= 4 else 0.45):
		_add_plain(block, 9.0 + tall * 16.0, colour)
		return
	_add_plain(block, 7.0, podium)
	var size := Vector2(minf(36.0, block.size.x), minf(34.0, block.size.y))
	var shift: float = (MathUtils.hash_cell(column, row + 9) - 0.5) * 10.0
	var lot := Rect2(block.get_center() - size / 2.0 + Vector2(shift, 0.0), size)
	_add_plain(lot, 40.0 + tall * 75.0, colour)
