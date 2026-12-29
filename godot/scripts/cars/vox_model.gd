class_name VoxModel
extends RefCounted
## A voxel model read from a MagicaVoxel .vox file: x forward, y to the right, z up.

const HEADER_SIZE = 8
const CHUNK_HEADER_SIZE = 12
const PALETTE_SIZE = 256

var size: Vector3i = Vector3i.ZERO
## Every filled cell as four bytes: x, y, z and the material's number, from 1.
var voxels := PackedByteArray()
## Colours by material number.
var palette := PackedColorArray()

## Materials of the whole box, empty cells being 0.
var _cells := PackedByteArray()


## Read a model from a file.
static func load_file(path: String) -> VoxModel:
	return VoxModel.new(FileAccess.get_file_as_bytes(path))


## Reads the contents of a .vox file.
func _init(data: PackedByteArray) -> void:
	if data.slice(0, 4).get_string_from_ascii() != "VOX ":
		push_error("This is not a MagicaVoxel file")
		return
	_read_chunks(data, HEADER_SIZE + CHUNK_HEADER_SIZE)
	_fill_cells()


## The material number in a cell; 0 if it is empty or outside.
func at(x: int, y: int, z: int) -> int:
	if x < 0 or y < 0 or z < 0 or x >= size.x or y >= size.y or z >= size.z:
		return 0
	return _cells[(x * size.y + y) * size.z + z]


## Read the size, the voxels and the palette; other chunks are skipped.
func _read_chunks(data: PackedByteArray, start: int) -> void:
	var at_byte: int = start
	while at_byte + CHUNK_HEADER_SIZE <= data.size():
		var id: String = data.slice(at_byte, at_byte + 4).get_string_from_ascii()
		var length: int = data.decode_u32(at_byte + 4)
		var content: int = at_byte + CHUNK_HEADER_SIZE
		match id:
			"SIZE":
				size.x = data.decode_u32(content)
				size.y = data.decode_u32(content + 4)
				size.z = data.decode_u32(content + 8)
			"XYZI":
				voxels = data.slice(
						content + 4, content + 4 + data.decode_u32(content) * 4
				)
			"RGBA":
				_read_palette(data, content)
		at_byte = content + length


## Read the palette. The file's first colour belongs to number 1.
func _read_palette(data: PackedByteArray, content: int) -> void:
	palette.resize(PALETTE_SIZE)
	for number: int in range(1, PALETTE_SIZE):
		var entry: int = content + (number - 1) * 4
		palette[number] = Color8(data[entry], data[entry + 1], data[entry + 2])


## Lay the voxels out in a full box so that neighbours can be looked up.
func _fill_cells() -> void:
	_cells.resize(size.x * size.y * size.z)
	for entry: int in range(0, voxels.size(), 4):
		var cell: int = (
				(voxels[entry] * size.y + voxels[entry + 1]) * size.z + voxels[entry + 2]
		)
		_cells[cell] = voxels[entry + 3]
