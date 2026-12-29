class_name WorldBuilder
extends RefCounted
## Builds everything there is to see of a circuit, step by step. It needs no scene tree, so it can
## run in the background while the menu stays responsive.

## What is being built now, for the loading message.
var stage: String = ""

var _circuit: Circuit
var _line: PackedFloat32Array
var _materials: WorldMaterials
var _root := Node3D.new()


## Takes the circuit and the racing line, which is drawn on the road.
func _init(circuit: Circuit, line: PackedFloat32Array) -> void:
	_circuit = circuit
	_line = line
	_materials = WorldMaterials.new(circuit.theme)


## The whole circuit as one node.
func build() -> Node3D:
	_root.name = "Circuit"
	stage = "Shaping the land"
	var field := HeightField.new(_circuit.surface)
	var ground_map := GroundMap.new()
	var plan := SceneryPlan.new(_circuit.path)
	plan.lay_ground(ground_map, field)
	stage = "Building the scenery"
	_add_scenery(plan, ground_map)
	if not _circuit.definition.is_street:
		ground_map.lay_trackside(_circuit.surface)
	stage = "Laying asphalt"
	var terrain := TerrainBuilder.new(field, _circuit.ground)
	_root.add_child(terrain.build(_materials.terrain(ground_map)))
	var outside: Color = JsonFile.to_colour(_circuit.theme["outside"])
	_root.add_child(terrain.build_outskirts(outside))
	var road := RoadBuilder.new(_circuit.surface, _line)
	_root.add_child(road.build(_materials.road(_circuit.path)))
	stage = "Putting up the fences"
	_root.add_child(BarrierBuilder.new(_circuit.surface, _materials).build())
	_root.add_child(StandBuilder.new(_circuit.surface, _materials).build())
	_root.add_child(BrakeBoards.new(_circuit.surface).build())
	_root.add_child(AdvertBuilder.new(_circuit, _materials).build())
	return _root


## Fields, towns, cities and trees, whichever the circuit's surroundings have.
func _add_scenery(plan: SceneryPlan, ground_map: GroundMap) -> void:
	var painted: Material = _materials.painted()
	var theme: Dictionary = _circuit.theme
	if theme["crops"]:
		var corn: Color = _materials.colour("corn")
		var farm := FarmPlanter.new(_circuit, ground_map, corn)
		_root.add_child(farm.plant().build("Corn", painted, FarmPlanter.SIGHT))
	if theme["city_blocks"]:
		var town := TownBuilder.new(
				_circuit, ground_map, _materials.colours["town_walls"]
		)
		_root.add_child(
				town.build().build("Town", _materials.building(), TownBuilder.SIGHT)
		)
	if not plan.town.is_empty():
		_add_town(plan)
	if plan.data.has("walls"):
		var city := CityBuilder.new(_circuit, plan)
		_root.add_child(city.build(_materials.building(), _materials.colour("podium")))
		var suburb := SuburbBuilder.new(_circuit, plan, ground_map, _materials)
		_root.add_child(suburb.build().build("Suburbs", painted, SuburbBuilder.SIGHT))
	var trees: BoxField = ForestPlanter.new(_circuit, ground_map).plant()
	if trees.count() > 0:
		_root.add_child(trees.build("Trees", painted, ForestPlanter.SIGHT))


## The landmarks, plain buildings and bridges of a real town.
func _add_town(plan: SceneryPlan) -> void:
	_root.add_child(LandmarkBuilder.new(_circuit, plan).build())
	var outlines := OutlineBuilder.new(_circuit, plan.data["walls"])
	_root.add_child(outlines.build(plan.town["buildings"], _materials.building()))
	var tarmac: Color = JsonFile.to_colour(_materials.colours["ground"]["tarmac"])
	var bridges := BridgeBuilder.new(_circuit, _materials.colour("wall"), tarmac)
	_root.add_child(bridges.build(plan.town["bridges"], _materials.painted()))
