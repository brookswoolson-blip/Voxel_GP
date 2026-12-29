class_name VoxelMesher
extends RefCounted
## Turns a voxel model into as few quads as possible. Neighbouring faces of the same material and
## slope become one quad, and slopes are smoothed so that curves don't look like stairs.

## The longest side of a quad, in voxels: short enough for dents to bend the bodywork.
const LONGEST = 7
const SMOOTH_REACH = 2
## How much of a face's shading comes from the shape around it rather than the face itself.
const SMOOTHNESS = 0.7
## Slopes are rounded to this many steps each way so that faces can be joined.
const SLOPE_STEPS = 4
const SLOPE_CODES = 2 * SLOPE_STEPS + 1
const CODES = SLOPE_CODES * SLOPE_CODES * SLOPE_CODES

var _model: VoxModel
var _voxel: float
var _origin: Vector3
var _data := CarMeshData.new()
## Smoothed slopes by cell, worked out once each.
var _slopes: Dictionary[int, Vector3] = {}
## Which cells are filled, with a margin of empty ones, and the steps from a cell to all around.
var _filled := PackedByteArray()
var _neighbour_steps := PackedInt32Array()
var _neighbour_moves: Array[Vector3i] = []


## A car's body, standing on the ground with its middle at the origin.
static func build_body(model: VoxModel) -> CarMeshData:
	var middle := Vector3(model.size.x / 2.0, model.size.y / 2.0, 0.0)
	return VoxelMesher.new(model, CarMaterials.shared().voxel_size, middle).build()


## A wheel round its own middle.
static func build_wheel(model: VoxModel) -> CarMeshData:
	var middle := Vector3(model.size) / 2.0
	return VoxelMesher.new(model, CarMaterials.shared().voxel_size, middle).build()


## Prepares to mesh a model whose voxel (0, 0, 0) is at `origin`.
func _init(model: VoxModel, voxel_size: float, origin: Vector3) -> void:
	_model = model
	_voxel = voxel_size
	_origin = origin
	_fill_padded()


## All visible faces as quads.
func build() -> CarMeshData:
	for axis: int in 3:
		for direction: int in [-1, 1]:
			var faces: Dictionary[int, PackedInt32Array] = _find_faces(axis, direction)
			for slice: int in faces:
				_join_faces(faces[slice], axis, direction, slice)
	return _data


## The visible faces that look one way, as one sheet per slice. A face is stored as its material
## and slope in one number; 0 is none.
func _find_faces(axis: int, direction: int) -> Dictionary[int, PackedInt32Array]:
	var sheets: Dictionary[int, PackedInt32Array] = {}
	var sheet_size: Vector2i = _sheet_size(axis)
	var step: Vector3i = Vector3i.ZERO
	step[axis] = direction
	var voxels: PackedByteArray = _model.voxels
	var depth: int = _model.size.y + 2 * SMOOTH_REACH
	var height: int = _model.size.z + 2 * SMOOTH_REACH
	var next: int = _padded_index(step.x, step.y, step.z)
	for entry: int in range(0, voxels.size(), 4):
		var x: int = voxels[entry]
		var y: int = voxels[entry + 1]
		var z: int = voxels[entry + 2]
		if _filled[(x * depth + y) * height + z + next] != 0:
			continue
		var cell := Vector3i(x, y, z)
		var slice: int = cell[axis]
		if not sheets.has(slice):
			sheets[slice] = PackedInt32Array()
			sheets[slice].resize(sheet_size.x * sheet_size.y)
		var place: int = cell[(axis + 1) % 3] * sheet_size.y + cell[(axis + 2) % 3]
		var code: int = _slope_code(cell, Vector3(step))
		sheets[slice][place] = voxels[entry + 3] * CODES + code
	return sheets


## Join a sheet's faces into rectangles.
func _join_faces(
		sheet: PackedInt32Array, axis: int, direction: int, slice: int
) -> void:
	var size: Vector2i = _sheet_size(axis)
	for row: int in size.x:
		for column: int in size.y:
			var key: int = sheet[row * size.y + column]
			if key == 0:
				continue
			var width: int = _run_length(sheet, size, row, column, key)
			var height: int = 1
			while height < LONGEST and row + height < size.x:
				if _run_length(sheet, size, row + height, column, key) < width:
					break
				height += 1
			for down: int in height:
				for across: int in width:
					sheet[(row + down) * size.y + column + across] = 0
			var area := Rect2i(row, column, height, width)
			_add_rectangle(area, axis, direction, slice, key)


## How many equal faces follow each other in a row, up to the longest quad.
func _run_length(
		sheet: PackedInt32Array, size: Vector2i, row: int, column: int, key: int
) -> int:
	var length: int = 0
	while length < LONGEST and column + length < size.y:
		if sheet[row * size.y + column + length] != key:
			break
		length += 1
	return length


## Add one rectangle of faces as a quad.
func _add_rectangle(
		area: Rect2i, axis: int, direction: int, slice: int, key: int
) -> void:
	var corners := PackedVector3Array()
	var turns: Array[Vector2i] = [
		area.position,
		Vector2i(area.end.x, area.position.y),
		area.end,
		Vector2i(area.position.x, area.end.y),
	]
	for turn: Vector2i in turns:
		var cell: Vector3 = Vector3.ZERO
		cell[axis] = slice + (1 if direction > 0 else 0)
		cell[(axis + 1) % 3] = turn.x
		cell[(axis + 2) % 3] = turn.y
		corners.append(_to_space(cell - _origin) * _voxel)
	if direction < 0:
		# Seen from the other side, the corners run the other way round.
		corners.reverse()
	var material: int = key / CODES
	var colour: Color = CarMaterials.shared().look(material, _model.palette)
	_data.add_quad(
			corners, _to_space(_slope_from(key % CODES)).normalized(), colour, material
	)


## Forward, right and up as the engine's directions: forward is -z there, and up is y.
func _to_space(place: Vector3) -> Vector3:
	return Vector3(place.y, place.z, -place.x)


## The rows and columns of a sheet across an axis.
func _sheet_size(axis: int) -> Vector2i:
	return Vector2i(_model.size[(axis + 1) % 3], _model.size[(axis + 2) % 3])


## The way a face slopes, as a number.
func _slope_code(cell: Vector3i, facing: Vector3) -> int:
	var slope: Vector3 = facing.lerp(_smooth_slope(cell), SMOOTHNESS).normalized()
	var steps := Vector3i((slope * SLOPE_STEPS).round()) + Vector3i.ONE * SLOPE_STEPS
	return (steps.x * SLOPE_CODES + steps.y) * SLOPE_CODES + steps.z


## The slope a number stands for.
func _slope_from(code: int) -> Vector3:
	var steps := Vector3i(
			code / (SLOPE_CODES * SLOPE_CODES),
			code / SLOPE_CODES % SLOPE_CODES,
			code % SLOPE_CODES
	)
	return Vector3(steps - Vector3i.ONE * SLOPE_STEPS)


## The direction out of the solid around a cell: away from its filled neighbours.
func _smooth_slope(cell: Vector3i) -> Vector3:
	var key: int = (cell.x * 256 + cell.y) * 256 + cell.z
	if _slopes.has(key):
		return _slopes[key]
	var away: Vector3i = Vector3i.ZERO
	var middle: int = _padded_index(cell.x, cell.y, cell.z)
	for number: int in _neighbour_steps.size():
		if _filled[middle + _neighbour_steps[number]] != 0:
			away -= _neighbour_moves[number]
	var slope := Vector3(away).normalized()
	_slopes[key] = slope
	return slope


## Copy which cells are filled into a box with empty cells all round. Looking at neighbours
## there needs no check for the edges, which is most of the time meshing takes.
func _fill_padded() -> void:
	var room: Vector3i = _model.size + Vector3i.ONE * 2 * SMOOTH_REACH
	_filled.resize(room.x * room.y * room.z)
	var voxels: PackedByteArray = _model.voxels
	for entry: int in range(0, voxels.size(), 4):
		_filled[_padded_index(voxels[entry], voxels[entry + 1], voxels[entry + 2])] = 1
	var origin: int = _padded_index(0, 0, 0)
	for x: int in range(-SMOOTH_REACH, SMOOTH_REACH + 1):
		for y: int in range(-SMOOTH_REACH, SMOOTH_REACH + 1):
			for z: int in range(-SMOOTH_REACH, SMOOTH_REACH + 1):
				_neighbour_steps.append(_padded_index(x, y, z) - origin)
				_neighbour_moves.append(Vector3i(x, y, z))


## Where a cell is in the padded box.
func _padded_index(x: int, y: int, z: int) -> int:
	var depth: int = _model.size.y + 2 * SMOOTH_REACH
	var height: int = _model.size.z + 2 * SMOOTH_REACH
	return ((x + SMOOTH_REACH) * depth + y + SMOOTH_REACH) * height + z + SMOOTH_REACH
