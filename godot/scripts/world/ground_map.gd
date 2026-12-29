class_name GroundMap
extends RefCounted
## What every square metre of the map is covered with, as a picture for the terrain shader.

enum Kind {
	GRASS,
	GRAVEL,
	TARMAC,
	PAVEMENT,
	SAND,
	WATER,
	SOIL,
	FIELD,
	SURF,
	LOT,
	MEADOW,
	BALLAST,
	PARK,
}

const SIZE = 2048

var _image: Image


## Starts with grass everywhere.
func _init() -> void:
	_image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_R8)


## Cover a rectangle of the map, given in metres from its middle.
func fill(area: Rect2, kind: Kind) -> void:
	var pixels := Rect2i(Rect2(area.position + Vector2.ONE * SIZE / 2.0, area.size))
	_image.fill_rect(pixels, _shade(kind))


## Cover everything inside an outline on the map, row by row.
func fill_outline(outline: PackedVector2Array, kind: Kind) -> void:
	var middle: Vector2 = Vector2.ONE * SIZE / 2.0
	var bounds := Rect2(outline[0], Vector2.ZERO)
	for point: Vector2 in outline:
		bounds = bounds.expand(point)
	var shade: Color = _shade(kind)
	var first: int = maxi(0, floori(bounds.position.y + middle.y))
	for row: int in range(first, mini(SIZE, ceili(bounds.end.y + middle.y))):
		var edges: PackedFloat32Array = _crossings(outline, row + 0.5 - middle.y)
		for pair: int in range(0, edges.size() - 1, 2):
			var left: int = maxi(0, roundi(edges[pair] + middle.x))
			var right: int = mini(SIZE, roundi(edges[pair + 1] + middle.x))
			if right > left:
				_image.fill_rect(Rect2i(left, row, right - left, 1), shade)


## Cover the square metre at a position.
func paint(position: Vector2, kind: Kind) -> void:
	var pixel := Vector2i((position + Vector2.ONE * SIZE / 2.0).floor())
	if pixel.x >= 0 and pixel.y >= 0 and pixel.x < SIZE and pixel.y < SIZE:
		_image.set_pixelv(pixel, _shade(kind))


## What covers a position.
func kind_at(position: Vector2) -> Kind:
	var pixel := Vector2i((position + Vector2.ONE * SIZE / 2.0).floor())
	return roundi(_image.get_pixelv(pixel.clampi(0, SIZE - 1)).r * 255.0) as Kind


## Lay the gravel traps and the pit lane beside the track.
func lay_trackside(surface: TrackSurface) -> void:
	var path: TrackPath = surface.path
	var from: float = path.definition.half_width
	var sides: Array[float] = []
	var side: float = from
	while side < TrackSurface.PIT_LANE_EDGE + from:
		sides.append(side)
		sides.append(-side)
		side += 0.6
	for index: int in path.count:
		for place: float in sides:
			var kind: TrackSurface.Kind = surface.kind_at(index, place)
			# Patches are a little larger than the steps between them, so that none are missed.
			var corner: Vector2 = path.point_beside(index, place) - Vector2.ONE * 0.7
			var patch := Rect2(corner, Vector2.ONE * 2.0)
			if kind == TrackSurface.Kind.GRAVEL:
				fill(patch, Kind.GRAVEL)
			elif kind == TrackSurface.Kind.ASPHALT:
				fill(patch, Kind.TARMAC)


## The picture as a texture.
func texture() -> ImageTexture:
	return ImageTexture.create_from_image(_image)


## A kind as the brightness that stands for it in the picture.
func _shade(kind: Kind) -> Color:
	return Color(kind / 255.0, 0.0, 0.0)


## Where an outline crosses a line running east, from west to east.
func _crossings(outline: PackedVector2Array, y: float) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	var from: Vector2 = outline[-1]
	for to: Vector2 in outline:
		if (from.y > y) != (to.y > y):
			found.append(lerpf(from.x, to.x, (y - from.y) / (to.y - from.y)))
		from = to
	found.sort()
	return found
