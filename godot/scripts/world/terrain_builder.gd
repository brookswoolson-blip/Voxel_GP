class_name TerrainBuilder
extends RefCounted
## Turns the height field into meshes: squares of land that are detailed near the track and
## coarser further away.

const SQUARES = 16
const NODES_PER_SQUARE = 32
const NEAR_TRACK = 130.0
const FAR_STEP = 4
## The edges of every square hang down this far to hide gaps beside coarser neighbours.
const SKIRT = 4.0
const OUTSKIRTS = 6000.0

var _field: HeightField
var _ground: GroundGrid


## Takes the heights and the grid of the wider land.
func _init(field: HeightField, ground: GroundGrid) -> void:
	_field = field
	_ground = ground


## All the land as one node.
func build(material: Material) -> Node3D:
	var root := Node3D.new()
	root.name = "Terrain"
	for row: int in SQUARES:
		for column: int in SQUARES:
			var first := Vector2i(column, row) * NODES_PER_SQUARE
			var node := MeshInstance3D.new()
			node.mesh = _build_square(first, _step_for(first))
			node.mesh.surface_set_material(0, material)
			root.add_child(node)
	return root


## A flat plain that carries on beyond the map's edges, below them and all other land.
func build_outskirts(colour: Color) -> MeshInstance3D:
	var total: float = 0.0
	var lowest: float = INF
	for height: float in _field.heights:
		lowest = minf(lowest, height)
	for node: int in HeightField.NODES:
		total += _field.at(node, 0) + _field.at(node, HeightField.NODES)
		total += _field.at(0, node) + _field.at(HeightField.NODES, node)
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = 1.0
	var plain := PlaneMesh.new()
	plain.size = Vector2.ONE * OUTSKIRTS
	plain.material = material
	var node := MeshInstance3D.new()
	node.name = "Outskirts"
	node.mesh = plain
	node.position.y = minf(total / (4 * HeightField.NODES) - 14.0, lowest - 1.0)
	return node


## How many nodes apart a square's corners are: every node near the track.
func _step_for(first: Vector2i) -> int:
	var half: int = NODES_PER_SQUARE / 2
	var middle: Vector2 = HeightField.position_of(first.x + half, first.y + half)
	return 1 if _ground.distance_at(middle) < NEAR_TRACK else FAR_STEP


## One square's mesh. Its first and last rows and columns are the skirt.
func _build_square(first: Vector2i, step: int) -> ArrayMesh:
	var cells: int = NODES_PER_SQUARE / step
	var across: int = cells + 3
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for row: int in across:
		for column: int in across:
			var inner := Vector2i(
					clampi(column - 1, 0, cells), clampi(row - 1, 0, cells)
			)
			var node: Vector2i = first + inner * step
			var is_skirt: bool = inner != Vector2i(column - 1, row - 1)
			var height: float = _field.at(node.x, node.y) - (SKIRT if is_skirt else 0.0)
			vertices.append(
					MathUtils.to_world(HeightField.position_of(node.x, node.y), height)
			)
			normals.append(_field.normal_at(node.x, node.y))
	for row: int in across - 1:
		for column: int in across - 1:
			var corner: int = row * across + column
			var below: int = corner + across
			indices.append_array(
					[corner, corner + 1, below, corner + 1, below + 1, below]
			)
	return _to_mesh(vertices, normals, indices)


## A mesh from its arrays.
func _to_mesh(
		vertices: PackedVector3Array, normals: PackedVector3Array, indices: PackedInt32Array
) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
