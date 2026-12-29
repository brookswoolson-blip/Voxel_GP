class_name BridgeBuilder
extends RefCounted
## Builds the bridges over a town's river: decks with a parapet and piers. The circuit's own
## bridges carry the road; the others are there to be seen.

const DECK_DEPTH = 1.3
## The deck's top lies this far below the road that runs on it.
const ROAD_DEPTH = 0.12
const PARAPET = 1.0
const PARAPET_WIDTH = 0.5
const PIER_GAP = 24.0
const PIER_LENGTH = 2.4
const PIER_ROOT = 3.0
const PIECE = 8

var _circuit: Circuit
var _concrete: Color
var _tarmac: Color
var _mesh := MeshBuilder.new()


## Takes the circuit and the colours of the decks and the streets on them.
func _init(circuit: Circuit, concrete: Color, tarmac: Color) -> void:
	_circuit = circuit
	_concrete = concrete
	_tarmac = tarmac


## The circuit's bridges and a town's others as one node.
func build(others: Array, material: Material) -> MeshInstance3D:
	_add_circuit_bridges()
	for bridge: Dictionary in others:
		_add_other(bridge)
	return _mesh.build_node("Bridges", material)


## A deck under every stretch of the circuit that is on a bridge.
func _add_circuit_bridges() -> void:
	var path: TrackPath = _circuit.path
	var half: float = path.definition.half_width + TrackSurface.WALL_THICKNESS
	var since_pier: float = 0.0
	for index: int in range(0, path.count, PIECE):
		var next: int = (index + PIECE) % path.count
		if not (path.is_bridge(index) and path.is_bridge(next)):
			since_pier = 0.0
			continue
		var from: Vector3 = MathUtils.to_world(path.points[index], path.heights[index])
		var to: Vector3 = MathUtils.to_world(path.points[next], path.heights[next])
		var down: Vector3 = Vector3.DOWN * ROAD_DEPTH
		_add_deck(from + down, to + down, half)
		since_pier += PIECE
		if since_pier >= PIER_GAP:
			_add_pier(to, from.direction_to(to), half)
			since_pier = 0.0


## A straight bridge from bank to bank, with a street and parapets.
func _add_other(bridge: Dictionary) -> void:
	var ends: Array[Vector3] = []
	for place: Array in bridge["line"]:
		var point: Vector2 = _circuit.path.from_layout(Vector2(place[0], place[1]))
		ends.append(MathUtils.to_world(point, _circuit.ground.height_at(point) + 0.2))
	var half: float = float(bridge["width"]) / 2.0
	var along: Vector3 = ends[0].direction_to(ends[1])
	var across: Vector3 = along.cross(Vector3.UP).normalized()
	_add_deck(ends[0], ends[1], half)
	var up: Vector3 = Vector3.UP * 0.05
	var edge: Vector3 = across * (half - PARAPET_WIDTH)
	(
			_mesh
			. add_quad(
					[
						ends[0] - edge + up,
						ends[1] - edge + up,
						ends[1] + edge + up,
						ends[0] + edge + up,
					],
					Vector3.UP,
					_tarmac
			)
	)
	for side: float in [-1.0, 1.0]:
		var middle: Vector3 = across * side * (half - PARAPET_WIDTH / 2.0)
		middle += Vector3.UP * PARAPET
		_add_beam(ends[0] + middle, ends[1] + middle, PARAPET_WIDTH / 2.0, PARAPET)
	var length: float = ends[0].distance_to(ends[1])
	for number: int in range(1, int(length / PIER_GAP)):
		_add_pier(ends[0] + along * number * PIER_GAP, along, half)


## One piece of deck.
func _add_deck(from: Vector3, to: Vector3, half: float) -> void:
	_add_beam(from, to, half, DECK_DEPTH)


## A beam between two places on its top: top, underside and both flanks.
func _add_beam(from: Vector3, to: Vector3, half: float, depth: float) -> void:
	var across: Vector3 = from.direction_to(to).cross(Vector3.UP).normalized() * half
	var down: Vector3 = Vector3.DOWN * depth
	var top: Array[Vector3] = [from - across, to - across, to + across, from + across]
	_mesh.add_quad(top, Vector3.UP, _concrete)
	_mesh.add_quad(
			[top[0] + down, top[1] + down, top[2] + down, top[3] + down],
			Vector3.DOWN,
			_concrete
	)
	_mesh.add_quad([top[0] + down, top[1] + down, top[1], top[0]], -across, _concrete)
	_mesh.add_quad([top[3] + down, top[2] + down, top[2], top[3]], across, _concrete)


## A pier across the whole deck, down into the river bed.
func _add_pier(top: Vector3, along: Vector3, half: float) -> void:
	var ground: float = _circuit.ground.height_at(Vector2(top.x, top.z)) - PIER_ROOT
	var forward := Vector3(along.x, 0.0, along.z).normalized()
	var across: Vector3 = forward.cross(Vector3.UP) * (half - 0.6)
	var points := PackedVector2Array()
	for corner: Vector3 in [
		-forward * PIER_LENGTH / 2.0 - across,
		forward * PIER_LENGTH / 2.0 - across,
		forward * PIER_LENGTH / 2.0 + across,
		-forward * PIER_LENGTH / 2.0 + across,
	]:
		points.append(Vector2(top.x + corner.x, top.z + corner.z))
	_mesh.add_prism(points, ground, top.y - DECK_DEPTH, _concrete)
