class_name RoadBuilder
extends RefCounted
## Builds the road as a strip along the centreline. The road shader draws lines, kerbs and edges
## from the distances and marks stored in the strip.

const POINTS_PER_ROW = 2
const SHOULDER = 5.0
const SKIRT = 0.8
## Marks for what lies beyond the white line, as the road shader reads them.
const MARK_GRAVEL = 0.5
const MARK_TARMAC = 1.0
## The racing line's place is stored as a share of this many metres.
const LINE_SCALE = 20.0

var _surface: TrackSurface
var _path: TrackPath
var _line: PackedFloat32Array
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _colours := PackedColorArray()


## Takes the track's edges and the racing line, which is darkened by rubber.
func _init(surface: TrackSurface, line: PackedFloat32Array) -> void:
	_surface = surface
	_path = surface.path
	_line = line


## The whole road.
func build(material: Material) -> MeshInstance3D:
	var rows: int = _path.count / POINTS_PER_ROW
	for row: int in rows + 1:
		var number: int = row * POINTS_PER_ROW if row < rows else _path.count
		_add_row(number, _sides_at(number % _path.count))
	var node := MeshInstance3D.new()
	node.name = "Road"
	node.mesh = _to_mesh(rows, _sides_at(0).size())
	node.mesh.surface_set_material(0, material)
	return node


## The side distances of the corners at a point: the road has no shoulders on a bridge.
func _sides_at(index: int) -> Array[float]:
	var half: float = _path.definition.half_width
	var is_bridge: bool = _path.is_bridge(index)
	var edge: float = half + (TrackSurface.WALL_THICKNESS if is_bridge else SHOULDER)
	return [-edge, -edge, -half, 0.0, half, edge, edge]


## One row of corners across the road; the outermost pair hangs down as a skirt.
func _add_row(number: int, sides: Array[float]) -> void:
	var index: int = number % _path.count
	var half: float = _path.definition.half_width
	var bank: float = _path.banks[index]
	var across := Vector3(_path.rights[index].x, bank, _path.rights[index].y)
	var along := Vector3(_path.forwards[index].x, 0.0, _path.forwards[index].y)
	var marks: Color = _marks_at(index)
	for place: int in sides.size():
		var side: float = _within_bend(index, sides[place])
		var height: float = _path.heights[index] + clampf(side, -half, half) * bank
		if place == 0 or place == sides.size() - 1:
			height -= SKIRT
		_vertices.append(MathUtils.to_world(_path.point_beside(index, side), height))
		_normals.append(across.cross(along).normalized())
		_uvs.append(Vector2(number * _path.spacing, side))
		_colours.append(marks)


## A side distance, kept short of the middle of a tight bend so that the strip doesn't fold.
func _within_bend(index: int, side: float) -> float:
	var bend: float = _path.curvatures[index]
	if side * bend <= 0.0:
		return side
	return (
			signf(side)
			* minf(absf(side), maxf(_path.definition.half_width, 0.9 / absf(bend)))
	)


## What the shader needs to know about this point of the lap, packed into a colour.
func _marks_at(index: int) -> Color:
	var bend: float = absf(_path.curvatures[index])
	var track: TrackDefinition = _path.definition
	var has_curb: bool = (
			bend > TrackSurface.CURB_BEND and not (track.is_street or track.is_oval)
	)
	return Color(
			1.0 if has_curb else 0.0,
			_mark_beyond(index, -1.0),
			_mark_beyond(index, 1.0),
			_line[index] / LINE_SCALE + 0.5
	)


## The mark for the ground beyond the line on one side.
func _mark_beyond(index: int, side: float) -> float:
	var place: float = maxf(_path.definition.half_width, TrackSurface.CURB_EDGE) + 0.3
	match _surface.kind_at(index, side * place):
		TrackSurface.Kind.ASPHALT:
			return MARK_TARMAC
		TrackSurface.Kind.GRAVEL:
			return MARK_GRAVEL
	return 0.0


## Join the rows into a mesh.
func _to_mesh(rows: int, across: int) -> ArrayMesh:
	var indices := PackedInt32Array()
	for row: int in rows:
		for place: int in across - 1:
			var corner: int = row * across + place
			var ahead: int = corner + across
			indices.append_array(
					[corner, ahead, corner + 1, corner + 1, ahead, ahead + 1]
			)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
