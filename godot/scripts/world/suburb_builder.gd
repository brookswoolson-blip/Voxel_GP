class_name SuburbBuilder
extends RefCounted
## The small things around the street circuits: houses and garden trees, palms, beach stands.

const PLOT = 9
const HOUSE = 6.0
const CLEAR_DISTANCE = 24.0
const FARTHEST = 700.0
const HOUSES_BELOW = 0.35
const TREES_BELOW = 0.6
const SIGHT = 700.0

var _circuit: Circuit
var _plan: SceneryPlan
var _ground_map: GroundMap
var _materials: WorldMaterials
var _tree: Color
var _boxes := BoxField.new()


## Takes the circuit, the plan of its surroundings and the map of the ground.
func _init(
		circuit: Circuit,
		plan: SceneryPlan,
		ground_map: GroundMap,
		materials: WorldMaterials
) -> void:
	_circuit = circuit
	_plan = plan
	_ground_map = ground_map
	_materials = materials
	_tree = JsonFile.to_colour(circuit.theme["tree"])


## Everything the plan asks for, as boxes.
func build() -> BoxField:
	if _plan.data.get("houses", false):
		for row: int in int(GroundGrid.MAP_SIZE) / PLOT:
			for column: int in int(GroundGrid.MAP_SIZE) / PLOT:
				_fill_plot(column, row)
	if _plan.data.has("palms"):
		_add_palms(_plan.data["palms"])
	if _plan.data.has("beach_stands"):
		_add_beach_stands(_plan.data["beach_stands"])
	return _boxes


## A house, a tree or nothing on one plot of open meadow.
func _fill_plot(column: int, row: int) -> void:
	var chance: float = MathUtils.hash_cell(column, row)
	if chance >= TREES_BELOW:
		return
	var spot := Vector2(column + 0.5, row + 0.5) * PLOT
	spot -= Vector2.ONE * GroundGrid.MAP_SIZE / 2.0
	var distance: float = _circuit.ground.distance_at(spot)
	if distance < CLEAR_DISTANCE or distance > FARTHEST:
		return
	var ground: GroundMap.Kind = _ground_map.kind_at(spot)
	if ground != GroundMap.Kind.MEADOW and ground != GroundMap.Kind.PARK:
		return
	var tall: float = MathUtils.hash_cell(row, column)
	var base: Vector3 = MathUtils.to_world(spot, _circuit.ground.height_at(spot) - 1.0)
	if chance < HOUSES_BELOW and ground == GroundMap.Kind.PARK:
		return
	if chance < HOUSES_BELOW:
		var walls: Array = _materials.colours["house_walls"]
		var colour: Color = JsonFile.to_colour(walls[column % walls.size()])
		_boxes.add(base, Vector3(HOUSE, 6.0 + tall * 4.0, HOUSE), colour)
	else:
		var tint := Color(tall * 0.07, tall * 0.11, 0.0)
		_boxes.add(base, Vector3(HOUSE, 7.0 + tall * 6.0, HOUSE), _tree + tint)


## A row of palms along the top of the beach.
func _add_palms(palms: Dictionary) -> void:
	for y: int in range(int(palms["from"]), int(palms["to"]), int(palms["every"])):
		var spot: Vector2 = _circuit.path.from_layout(Vector2(palms["x"], y))
		if _circuit.ground.distance_at(spot) < 14.0:
			continue
		var base: Vector3 = MathUtils.to_world(
				spot, _circuit.ground.height_at(spot) - 1.0
		)
		_boxes.add(base, Vector3(0.7, 8.5, 0.7), Color(0.5, 0.42, 0.3))
		_boxes.add(base + Vector3.UP * 8.0, Vector3(5.0, 0.9, 1.4), _tree)
		_boxes.add(base + Vector3.UP * 8.0, Vector3(1.4, 0.9, 5.0), _tree)
		_boxes.add(base + Vector3.UP * 8.6, Vector3(2.0, 0.9, 2.0), _tree)


## Grandstands that back onto the beach, in rising rows of two colours.
func _add_beach_stands(stands: Dictionary) -> void:
	var seat: Color = JsonFile.to_colour(_materials.colours["stand"]["seat"])
	var tread: Color = JsonFile.to_colour(_materials.colours["stand"]["tread"])
	var clear: float = _circuit.definition.half_width + 6.0
	for y: int in range(int(stands["from"]), int(stands["to"]), int(stands["every"])):
		for x: int in range(int(stands["x"][0]), int(stands["x"][1]), 2):
			var spot := Vector2(x + 1.0, y + float(stands["length"]) / 2.0)
			var place: Vector2 = _circuit.path.from_layout(spot)
			var nearest: int = _circuit.path.nearest_anywhere(place)
			if place.distance_to(_circuit.path.points[nearest]) < clear:
				continue
			var height: float = 2.5 + (x - float(stands["x"][0])) * 0.6
			var base: Vector3 = MathUtils.to_world(
					place, _circuit.ground.height_at(place) - 1.0
			)
			var colour: Color = seat if x / 2 % 2 == 0 else tread
			_boxes.add(base, Vector3(2.0, height, stands["length"]), colour)
