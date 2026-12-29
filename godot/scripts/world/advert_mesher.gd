class_name AdvertMesher
extends RefCounted
## Turns an advert's picture into a voxel sign, one voxel for every pixel. The commonest colour is
## the board, and everything painted on it stands out by one voxel. The mesh is measured in
## voxels, with the middle of its lower edge at the origin and its front towards +z.

const FOLDER = "res://assets/adverts"

## The colour of the board itself.
var board_colour: Color

var _picture: Image
var _size: Vector2i
## 1 for every pixel that stands out, row by row.
var _raised := PackedByteArray()
var _mesh := MeshBuilder.new()


## Reads the picture of an advert. It is imported as an Image rather than a texture, because only
## the main thread can get a texture's pixels back.
func _init(advert: String) -> void:
	_picture = load(FOLDER.path_join(advert + ".png"))
	_size = _picture.get_size()
	board_colour = _find_board_colour()
	for y: int in _size.y:
		for x: int in _size.x:
			_raised.append(0 if _picture.get_pixel(x, y) == board_colour else 1)


## How many voxels the sign is wide and high.
func size() -> Vector2i:
	return _size


## The front of the sign.
func build() -> ArrayMesh:
	_add_front(Rect2i(Vector2i.ZERO, _size), 0.0)
	_add_edges()
	_add_raised_fronts()
	return _mesh.build(_material())


## The picture on a dull surface, with hard edges between the voxels.
func _material() -> StandardMaterial3D:
	# Smaller copies keep the words from shimmering far away.
	var copy: Image = _picture.duplicate()
	copy.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(copy)
	material.texture_filter = (
			BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	)
	material.texture_repeat = false
	material.roughness = 0.95
	material.metallic_specular = 0.15
	return material


## The colour most of the picture has.
func _find_board_colour() -> Color:
	var counts: Dictionary[Color, int] = {}
	var commonest: Color = _picture.get_pixel(0, 0)
	for y: int in _size.y:
		for x: int in _size.x:
			var colour: Color = _picture.get_pixel(x, y)
			counts[colour] = counts.get(colour, 0) + 1
			if counts[colour] > counts[commonest]:
				commonest = colour
	return commonest


## Whether a pixel stands out. Nothing does outside the picture.
func _is_raised(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= _size.x or y >= _size.y:
		return false
	return _raised[y * _size.x + x] == 1


## Cover everything that stands out with as few rectangles as is easy.
func _add_raised_fronts() -> void:
	var left: PackedByteArray = _raised.duplicate()
	for y: int in _size.y:
		for x: int in _size.x:
			if left[y * _size.x + x] == 0:
				continue
			var area := Rect2i(x, y, _run_length(left, x, y), 1)
			while (
					area.end.y < _size.y and _run_length(left, x, area.end.y) >= area.size.x
			):
				area.size.y += 1
			for row: int in range(area.position.y, area.end.y):
				for column: int in range(area.position.x, area.end.x):
					left[row * _size.x + column] = 0
			_add_front(area, 1.0)


## How many pixels in a row are still to be covered.
func _run_length(left: PackedByteArray, x: int, y: int) -> int:
	var length: int = 0
	while x + length < _size.x and left[y * _size.x + x + length] == 1:
		length += 1
	return length


## The sides of everything that stands out, in runs along rows and columns.
func _add_edges() -> void:
	for side: int in [-1, 1]:
		for y: int in _size.y:
			_add_edge_runs(y, Vector2i(0, side), true)
		for x: int in _size.x:
			_add_edge_runs(x, Vector2i(side, 0), false)


## The sides along one row or column that face one way.
func _add_edge_runs(line: int, facing: Vector2i, is_row: bool) -> void:
	var length: int = _size.x if is_row else _size.y
	var start: int = -1
	for step: int in length + 1:
		var pixel := Vector2i(step, line) if is_row else Vector2i(line, step)
		var is_edge: bool = (
				_is_raised(pixel.x, pixel.y)
				and not _is_raised(pixel.x + facing.x, pixel.y + facing.y)
		)
		if is_edge and start < 0:
			start = step
		elif not is_edge and start >= 0:
			_add_edge(line, facing, Vector2i(start, step))
			start = -1


## One side, painted like the pixels it belongs to.
func _add_edge(line: int, facing: Vector2i, reach: Vector2i) -> void:
	var across: float = line + 0.5
	var border: float = across + 0.5 * (facing.x + facing.y)
	var from := Vector2(reach.x, border) if facing.x == 0 else Vector2(border, reach.x)
	var to := Vector2(reach.y, border) if facing.x == 0 else Vector2(border, reach.y)
	var inwards := Vector2(facing) * 0.5
	var uvs: PackedVector2Array = [
		_uv(from - inwards), _uv(to - inwards), _uv(to - inwards), _uv(from - inwards)
	]
	var corners: PackedVector3Array = [
		_spot(from, 0.0), _spot(to, 0.0), _spot(to, 1.0), _spot(from, 1.0)
	]
	_mesh.add_mapped_quad(corners, Vector3(facing.x, -facing.y, 0.0), Color.WHITE, uvs)


## A rectangle of the picture facing forward.
func _add_front(area: Rect2i, depth: float) -> void:
	var corners := PackedVector3Array()
	var uvs := PackedVector2Array()
	for turn: Vector2i in [
		area.position,
		Vector2i(area.end.x, area.position.y),
		area.end,
		Vector2i(area.position.x, area.end.y),
	]:
		corners.append(_spot(Vector2(turn), depth))
		uvs.append(_uv(Vector2(turn)))
	_mesh.add_mapped_quad(corners, Vector3.BACK, Color.WHITE, uvs)


## A place in the picture, counted from its upper left corner, as a place on the sign.
func _spot(pixel: Vector2, depth: float) -> Vector3:
	return Vector3(pixel.x - _size.x / 2.0, _size.y - pixel.y, depth)


## A place in the picture as a share of its size.
func _uv(pixel: Vector2) -> Vector2:
	return pixel / Vector2(_size)
