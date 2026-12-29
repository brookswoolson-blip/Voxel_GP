class_name MeshBuilder
extends RefCounted
## Collects flat-shaded quads and boxes and turns them into one mesh.

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colours := PackedColorArray()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()


## Whether nothing has been added.
func is_empty() -> bool:
	return _vertices.is_empty()


## Add a quad given its corners in order round the edge and roughly the way it faces.
func add_quad(corners: PackedVector3Array, facing: Vector3, colour: Color) -> void:
	add_mapped_quad(corners, facing, colour, PackedVector2Array())


## Add a quad with a texture position for each corner.
func add_mapped_quad(
		corners: PackedVector3Array, facing: Vector3, colour: Color, uvs: PackedVector2Array
) -> void:
	var normal: Vector3 = (
			(corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	)
	if normal == Vector3.ZERO:
		normal = (corners[3] - corners[0]).cross(corners[2] - corners[0]).normalized()
	var first: int = _vertices.size()
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if normal.dot(facing) < 0.0:
		# The corners run the other way round: turn the triangles over.
		normal = -normal
		order = [0, 2, 1, 0, 3, 2]
	_vertices.append_array(corners)
	for corner: int in 4:
		_normals.append(normal)
		_colours.append(colour)
		_uvs.append(uvs[corner] if not uvs.is_empty() else Vector2.ZERO)
	for corner: int in order:
		_indices.append(first + corner)


## Add an upright box without a floor, from its lowest corner and its size.
func add_box(corner: Vector3, size: Vector3, colour: Color) -> void:
	add_frustum(corner, size, Vector2.ZERO, colour)


## Add a box whose top is drawn in on every side by inset, as for a hipped roof.
func add_frustum(corner: Vector3, size: Vector3, inset: Vector2, colour: Color) -> void:
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for turn: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var base := Vector3(turn.x * size.x, 0.0, turn.y * size.z)
		var pull := Vector3(
				inset.x * (1.0 - 2.0 * turn.x), 0.0, inset.y * (1.0 - 2.0 * turn.y)
		)
		low.append(corner + base)
		high.append(corner + base + pull + Vector3.UP * size.y)
	var middle: Vector3 = corner + Vector3(size.x, 0.0, size.z) / 2.0
	for side: int in 4:
		var next: int = (side + 1) % 4
		var outwards: Vector3 = (low[side] + low[next]) / 2.0 - middle
		add_quad([low[side], low[next], high[next], high[side]], outwards, colour)
	if inset.x * 2.0 < size.x and inset.y * 2.0 < size.z:
		add_quad(high, Vector3.UP, colour)


## The finished mesh with one material.
func build(material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


## The finished mesh as a node.
func build_node(node_name: String, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = build(material)
	return node
