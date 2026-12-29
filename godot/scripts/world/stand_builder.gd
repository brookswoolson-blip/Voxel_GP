class_name StandBuilder
extends RefCounted
## Builds the grandstands and the pit building beside the track.

const ROW_DEPTH = 0.8
const FRONT_HEIGHT = 1.2
const FRONT_DEPTH = 0.3
const AISLE_EVERY = 14
const AISLE_WIDTH = 2
const PIT_HEIGHT = 6.5
const PIT_ROOF_EDGE = 0.6
const PIT_ROOF_DEPTH = 2.0
const PIT_POINTS = 6

var _surface: TrackSurface
var _path: TrackPath
var _colours: Dictionary
var _materials: WorldMaterials
var _extra: float
var _mesh := MeshBuilder.new()


## Takes the track's edges and the materials to build with.
func _init(surface: TrackSurface, materials: WorldMaterials) -> void:
	_surface = surface
	_path = surface.path
	_materials = materials
	_colours = materials.colours["stand"]
	_extra = _path.definition.half_width - TrackSurface.STANDARD_HALF_WIDTH


## Every stand and the pit building as one node.
func build() -> MeshInstance3D:
	for stand: TracksideRange in _path.definition.stands:
		_add_stand(stand)
	if _path.definition.pit != null:
		_add_pit_building(_path.definition.pit.side)
	return _mesh.build_node("Stands", _materials.painted())


## One stand: blocks of seats with an aisle between them.
func _add_stand(stand: TracksideRange) -> void:
	var first: int = stand.first_index(_path.count)
	var total: int = stand.point_count(_path.count)
	var place: int = 0
	while place < total:
		var is_aisle: bool = place % AISLE_EVERY == 0
		var length: int = AISLE_WIDTH if is_aisle else (AISLE_EVERY - AISLE_WIDTH) / 2
		var end: int = mini(place + length, total)
		_add_block(
				(first + place) % _path.count, (first + end) % _path.count, stand, is_aisle
		)
		place = end
	_add_side(first, stand)
	_add_side((first + total) % _path.count, stand)


## One block between two centreline points: a front wall, then rows of steps and seats.
func _add_block(index: int, next: int, stand: TracksideRange, is_aisle: bool) -> void:
	var front: float = TrackSurface.STAND_FRONT + _extra
	var back: float = TrackSurface.STAND_BACK + _extra
	_add_riser(index, next, stand.side, front, Vector2(-1.0, FRONT_HEIGHT), "front")
	_add_tread(
			index,
			next,
			stand.side,
			Vector2(front, front + FRONT_DEPTH),
			FRONT_HEIGHT,
			"front"
	)
	var place: float = front + FRONT_DEPTH
	var height: float = FRONT_HEIGHT
	while place < back:
		var middle: float = place + ROW_DEPTH / 2.0
		var end: float = place + ROW_DEPTH
		var next_height: float = height + ROW_DEPTH * stand.slope
		var tread := Vector2(place, middle)
		var seat := Vector2(middle, end)
		_add_tread(index, next, stand.side, tread, height, _look(is_aisle, "tread"))
		_add_tread(index, next, stand.side, seat, height, _look(is_aisle, "seat"))
		if end < back:
			var rise := Vector2(height, next_height)
			_add_riser(index, next, stand.side, end, rise, _look(is_aisle, "riser"))
			height = next_height
		place = end
	_add_back(index, next, stand.side, place, height)


## Aisles are plain concrete.
func _look(is_aisle: bool, usual: String) -> String:
	return "aisle" if is_aisle else usual


## A level strip between two distances from the centreline.
func _add_tread(
		index: int, next: int, side: int, reach: Vector2, height: float, look: String
) -> void:
	var corners: PackedVector3Array = _flat(index, next, side, reach, height)
	_mesh.add_quad(corners, Vector3.UP, JsonFile.to_colour(_colours[look]))


## An upright strip facing the track, between two heights.
func _add_riser(
		index: int, next: int, side: int, distance: float, heights: Vector2, look: String
) -> void:
	var colour: Color = JsonFile.to_colour(_colours[look])
	_mesh.add_quad(
			_upright(index, next, side, distance, heights), _towards(index, side), colour
	)


## The wall behind a stand.
func _add_back(
		index: int, next: int, side: int, distance: float, height: float
) -> void:
	var corners: PackedVector3Array = _upright(
			index, next, side, distance, Vector2(-3.0, height)
	)
	_mesh.add_quad(
			corners, -_towards(index, side), JsonFile.to_colour(_colours["riser"])
	)


## The closed end of a stand.
func _add_side(index: int, stand: TracksideRange) -> void:
	var front: float = TrackSurface.STAND_FRONT + _extra
	var back: float = TrackSurface.STAND_BACK + _extra
	var top: float = FRONT_HEIGHT + (back - front) * stand.slope
	var corners: PackedVector3Array = [
		_spot(index, stand.side, front, -3.0),
		_spot(index, stand.side, back, -3.0),
		_spot(index, stand.side, back, top - stand.slope),
		_spot(index, stand.side, front, FRONT_HEIGHT),
	]
	var along: Vector3 = MathUtils.to_world(_path.forwards[index], 0.0)
	_mesh.add_quad(corners, along, JsonFile.to_colour(_colours["riser"]))
	_mesh.add_quad(corners, -along, JsonFile.to_colour(_colours["riser"]))


## The garages: a long box with a red edge along the back of its roof.
func _add_pit_building(side: int) -> void:
	for index: int in range(0, _path.count - PIT_POINTS, PIT_POINTS):
		if (
				_surface.has_pit_building(index)
				and _surface.has_pit_building(index + PIT_POINTS)
		):
			_add_pit_piece(index, index + PIT_POINTS, side)
			for end: int in [index, index + PIT_POINTS]:
				var beyond: int = end + (PIT_POINTS if end > index else -PIT_POINTS)
				if not _surface.has_pit_building(beyond):
					_add_pit_end(end, side)


## One length of the pit building.
func _add_pit_piece(index: int, next: int, side: int) -> void:
	var wall: Color = _materials.colour("pit_building")
	var roof: Color = _materials.colour("pit_roof")
	var front: float = TrackSurface.PIT_LANE_EDGE + _extra
	var back: float = TrackSurface.STAND_BACK + _extra
	var edge: float = back - PIT_ROOF_DEPTH
	var high: float = PIT_HEIGHT + PIT_ROOF_EDGE
	var towards: Vector3 = _towards(index, side)
	_mesh.add_quad(
			_upright(index, next, side, front, Vector2(-1.0, PIT_HEIGHT)), towards, wall
	)
	_mesh.add_quad(
			_flat(index, next, side, Vector2(front, edge), PIT_HEIGHT), Vector3.UP, wall
	)
	_mesh.add_quad(
			_upright(index, next, side, edge, Vector2(PIT_HEIGHT, high)), towards, roof
	)
	_mesh.add_quad(
			_flat(index, next, side, Vector2(edge, back), high), Vector3.UP, roof
	)
	_mesh.add_quad(
			_upright(index, next, side, back, Vector2(-3.0, high)), -towards, wall
	)


## The wall at one end of the pit building.
func _add_pit_end(index: int, side: int) -> void:
	var front: float = TrackSurface.PIT_LANE_EDGE + _extra
	var back: float = TrackSurface.STAND_BACK + _extra
	var corners: PackedVector3Array = [
		_spot(index, side, front, -3.0),
		_spot(index, side, back, -3.0),
		_spot(index, side, back, PIT_HEIGHT),
		_spot(index, side, front, PIT_HEIGHT),
	]
	var along: Vector3 = MathUtils.to_world(_path.forwards[index], 0.0)
	_mesh.add_quad(corners, along, _materials.colour("pit_building"))
	_mesh.add_quad(corners, -along, _materials.colour("pit_building"))


## The corners of a level piece.
func _flat(
		index: int, next: int, side: int, reach: Vector2, height: float
) -> PackedVector3Array:
	return [
		_spot(index, side, reach.x, height),
		_spot(next, side, reach.x, height),
		_spot(next, side, reach.y, height),
		_spot(index, side, reach.y, height),
	]


## The corners of an upright piece.
func _upright(
		index: int, next: int, side: int, distance: float, heights: Vector2
) -> PackedVector3Array:
	return [
		_spot(index, side, distance, heights.x),
		_spot(next, side, distance, heights.x),
		_spot(next, side, distance, heights.y),
		_spot(index, side, distance, heights.y),
	]


## The direction from a stand to the track.
func _towards(index: int, side: int) -> Vector3:
	return MathUtils.to_world(_path.rights[index] * -side, 0.0)


## A place beside the track at a height above the road's edge.
func _spot(index: int, side: int, distance: float, height: float) -> Vector3:
	var edge: float = side * _path.definition.half_width * _path.banks[index]
	var place: Vector2 = _path.point_beside(index, side * distance)
	return MathUtils.to_world(place, _path.heights[index] + edge + height)
