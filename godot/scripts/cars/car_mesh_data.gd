class_name CarMeshData
extends RefCounted
## The quads a voxel car or wheel is drawn with, in metres, before they become a mesh. Keeping
## them makes it possible to dent a car.

const CORNERS = 4

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colours := PackedColorArray()
## The material number of every quad.
var materials := PackedByteArray()


## How many quads there are.
func quad_count() -> int:
	return materials.size()


## A copy that can be changed on its own.
func copy() -> CarMeshData:
	var twin := CarMeshData.new()
	twin.vertices = vertices.duplicate()
	twin.normals = normals
	twin.colours = colours.duplicate()
	twin.materials = materials
	return twin


## Add a quad with its corners in drawing order.
func add_quad(
		corners: PackedVector3Array, normal: Vector3, colour: Color, material: int
) -> void:
	vertices.append_array(corners)
	for _corner: int in CORNERS:
		normals.append(normal)
		colours.append(colour)
	materials.append(material)


## The quads as a mesh.
func to_mesh() -> ArrayMesh:
	var indices := PackedInt32Array()
	for quad: int in quad_count():
		var first: int = quad * CORNERS
		indices.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
