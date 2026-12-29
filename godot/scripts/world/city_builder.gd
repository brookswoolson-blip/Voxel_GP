class_name CityBuilder
extends RefCounted
## Puts up the buildings of the street circuits: named towers, then the remaining blocks.

const STREET_MARGIN = 10.0
const LEAST_LOT = 20.0
const ROAD_MARGIN = 3.0
## The least gap between a named building and a plain one.
const NEIGHBOUR_GAP = 3.0

var _plan: SceneryPlan
var _circuit: Circuit
var _mesh := MeshBuilder.new()
var _wall_colours: Array[Color] = []
## Ground on the map that named buildings stand on.
var _taken: Array[Rect2] = []


## Takes the circuit, the plan of its surroundings and ground that is already built on.
func _init(circuit: Circuit, plan: SceneryPlan, taken: Array[Rect2] = []) -> void:
	_circuit = circuit
	_plan = plan
	_taken = taken.duplicate()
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
			if _plan.data["kind"] == "beachfront":
				_fill_beach_block(block, column, row, podium)
			else:
				_fill_downtown_block(block, column, row)
	return _mesh.build_node("Buildings", material)


## Whether a building on this part of the map would keep off the circuit.
func is_clear_of_road(place: Rect2) -> bool:
	var margin: float = _circuit.definition.half_width + ROAD_MARGIN
	var kept: Rect2 = place.grow(margin)
	for index: int in range(0, _circuit.path.count, 4):
		if kept.has_point(_circuit.path.points[index]):
			return false
	return true


## A named tower, with its own kind of top.
func _add_tower(tower: Dictionary) -> void:
	var size := Vector2(tower["width"], tower["depth"])
	var place := Rect2(_plan.centre_of(tower) - size / 2.0, size)
	if not is_clear_of_road(place):
		return
	_taken.append(place)
	var colour: Color = JsonFile.to_colour(tower["wall"])
	TowerShapes.add(
			_mesh,
			_corner_of(place),
			Vector3(size.x, tower["height"], size.y),
			colour,
			tower["top"]
	)


## A plain building on a lot of the layout, if it fits.
func _add_plain(lot: Rect2, height: float, colour: Color) -> void:
	var place: Rect2 = _plan.to_map(
			lot.position.x, lot.position.y, lot.end.x, lot.end.y
	)
	if is_clear_of_road(place) and not _is_taken(place):
		var size := Vector3(lot.size.x, height, lot.size.y)
		TowerShapes.add(_mesh, _corner_of(place), size, colour, "flat")


## Whether a named building stands on a part of the map or right beside it.
func _is_taken(place: Rect2) -> bool:
	var kept: Rect2 = place.grow(NEIGHBOUR_GAP)
	return _taken.any(func(other: Rect2) -> bool: return kept.intersects(other))


## The lowest corner of a building on a part of the map, on the ground below its middle.
func _corner_of(place: Rect2) -> Vector3:
	var ground: float = _circuit.ground.height_at(place.get_center())
	return MathUtils.to_world(place.position, ground)


## Low and middling buildings, four lots to a block.
func _fill_downtown_block(block: Rect2, column: int, row: int) -> void:
	for lot: Rect2 in _lots_in(block):
		var chance: float = MathUtils.hash_cell(
				column * 31 + int(lot.position.x * 7.0),
				row * 17 + int(lot.position.y * 3.0)
		)
		if chance < 0.18:
			continue
		var tall: float = MathUtils.hash_cell(row, column + int(lot.position.x))
		var colour: Color = _wall_colours[int(chance * 49.0) % _wall_colours.size()]
		_add_plain(lot, 8.0 + tall * tall * 34.0, colour)


## The four lots of a downtown block.
func _lots_in(block: Rect2) -> Array[Rect2]:
	var size: Vector2 = block.size / 2.0 - Vector2.ONE * 2.0
	var lots: Array[Rect2] = []
	for turn: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		lots.append(Rect2(block.position + turn * (size + Vector2.ONE * 4.0), size))
	return lots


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
