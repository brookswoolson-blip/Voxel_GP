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


## Add upright walls along an outline (map positions in order round it) and a flat roof.
func add_prism(
		outline: PackedVector2Array, foot: float, top: float, colour: Color
) -> void:
	var is_clockwise: bool = Geometry2D.is_polygon_clockwise(outline)
	for index: int in outline.size():
		var from: Vector2 = outline[index]
		var to: Vector2 = outline[(index + 1) % outline.size()]
		var outwards: Vector2 = (
				(to - from).orthogonal() * (-1.0 if is_clockwise else 1.0)
		)
		var corners: PackedVector3Array = [
			MathUtils.to_world(from, foot),
			MathUtils.to_world(to, foot),
			MathUtils.to_world(to, top),
			MathUtils.to_world(from, top),
		]
		add_quad(corners, MathUtils.to_world(outwards, 0.0), colour)
	_add_roof(outline, top, colour)


## Add everything in another mesh, moved and turned.
func add_mesh(other: MeshBuilder, place: Transform3D) -> void:
	var first: int = _vertices.size()
	_vertices.append_array(place * other._vertices)
	_normals.append_array(Transform3D(place.basis, Vector3.ZERO) * other._normals)
	_colours.append_array(other._colours)
	_uvs.append_array(other._uvs)
	for index: int in other._indices:
		_indices.append(first + index)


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


## A flat roof over an outline, facing up.
func _add_roof(outline: PackedVector2Array, height: float, colour: Color) -> void:
	var first: int = _vertices.size()
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	for point: Vector2 in outline:
		_vertices.append(MathUtils.to_world(point, height))
		_normals.append(Vector3.UP)
		_colours.append(colour)
		_uvs.append(Vector2.ZERO)
	for corner: int in range(0, triangles.size(), 3):
		var a: Vector2 = outline[triangles[corner]]
		var b: Vector2 = outline[triangles[corner + 1]]
		var c: Vector2 = outline[triangles[corner + 2]]
		var is_turned: bool = (b - a).cross(c - a) < 0.0
		_indices.append(first + triangles[corner])
		_indices.append(first + triangles[corner + (2 if is_turned else 1)])
		_indices.append(first + triangles[corner + (1 if is_turned else 2)])
