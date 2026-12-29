class_name OutlineBuilder
extends RefCounted
## Puts up a real town's plain buildings on the ground they really cover.

const FOUNDATION = 1.0

var _circuit: Circuit
var _colours: Array[Color] = []
var _mesh := MeshBuilder.new()


## Takes the circuit and the wall colours to choose from.
func _init(circuit: Circuit, walls: Array) -> void:
	_circuit = circuit
	for channels: Array in walls:
		_colours.append(JsonFile.to_colour(channels))


## Every building as one node.
func build(buildings: Array, material: Material) -> MeshInstance3D:
	for number: int in buildings.size():
		var share: float = MathUtils.hash_cell(number, 17)
		var colour: Color = _colours[int(share * _colours.size())]
		_add_building(buildings[number], colour)
	return _mesh.build_node("PlainBuildings", material)


## Straight walls on every side of an outline and a flat roof.
func _add_building(building: Dictionary, colour: Color) -> void:
	var points := PackedVector2Array()
	var lowest: float = INF
	var highest: float = -INF
	for place: Array in building["outline"]:
		var point: Vector2 = _circuit.path.from_layout(Vector2(place[0], place[1]))
		var ground: float = _circuit.ground.height_at(point)
		points.append(point)
		lowest = minf(lowest, ground)
		highest = maxf(highest, ground)
	# On a slope the height counts from the middle of it, as a surveyor would take it.
	var roof: float = (lowest + highest) / 2.0 + float(building["height"])
	_mesh.add_prism(points, lowest - FOUNDATION, maxf(roof, highest + 2.0), colour)
