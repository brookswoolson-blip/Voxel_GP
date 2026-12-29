class_name BoxField
extends RefCounted
## Very many upright boxes (trees, corn, houses), drawn in batches by square of the map so that
## squares out of sight cost nothing.

const SQUARE = 128.0
const FLOATS_PER_BOX = 16

var _batches: Dictionary[Vector2i, PackedFloat32Array] = {}


## Add a box standing on a base point, by the middle of its floor.
func add(base: Vector3, size: Vector3, colour: Color) -> void:
	var square := Vector2i(floori(base.x / SQUARE), floori(base.z / SQUARE))
	if not _batches.has(square):
		_batches[square] = PackedFloat32Array()
	# Three rows of the box's transform, then its colour: the layout a MultiMesh buffer has.
	var row_x: PackedFloat32Array = [size.x, 0.0, 0.0, base.x]
	var row_y: PackedFloat32Array = [0.0, size.y, 0.0, base.y + size.y / 2.0]
	var row_z: PackedFloat32Array = [0.0, 0.0, size.z, base.z]
	var batch: PackedFloat32Array = _batches[square]
	batch.append_array(row_x)
	batch.append_array(row_y)
	batch.append_array(row_z)
	batch.append_array([colour.r, colour.g, colour.b, 1.0])
	_batches[square] = batch


## How many boxes there are.
func count() -> int:
	var total: int = 0
	for batch: PackedFloat32Array in _batches.values():
		total += batch.size() / FLOATS_PER_BOX
	return total


## One node holding a batch of boxes per square of the map.
func build(node_name: String, material: Material, sight: float) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = material
	for square: Vector2i in _batches:
		var boxes := MultiMesh.new()
		boxes.transform_format = MultiMesh.TRANSFORM_3D
		boxes.use_colors = true
		boxes.mesh = box
		boxes.instance_count = _batches[square].size() / FLOATS_PER_BOX
		boxes.buffer = _batches[square]
		var node := MultiMeshInstance3D.new()
		node.multimesh = boxes
		node.visibility_range_end = sight + SQUARE
		root.add_child(node)
	return root
