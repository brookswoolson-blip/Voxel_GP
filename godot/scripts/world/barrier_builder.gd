class_name BarrierBuilder
extends RefCounted
## Builds the walls beside the track and the wire fences: on top of street walls, and all round
## the grounds of other circuits.

const STREET_WALL = 1.1
const OVAL_WALL = 1.25
const WALL_FENCE = 2.6
const GROUND_FENCE = 3.4
const POINTS_PER_PIECE = 2
const POINTS_PER_POST = 6
const POST_WIDTH = 0.14

var _surface: TrackSurface
var _path: TrackPath
var _materials: WorldMaterials
var _walls := MeshBuilder.new()
var _mesh := MeshBuilder.new()
var _posts := BoxField.new()


## Takes the track's edges and the materials to build with.
func _init(surface: TrackSurface, materials: WorldMaterials) -> void:
	_surface = surface
	_path = surface.path
	_materials = materials


## All walls and fences as one node.
func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Barriers"
	for side: float in [-1.0, 1.0]:
		for index: int in range(0, _path.count, POINTS_PER_PIECE):
			var next: int = mini(index + POINTS_PER_PIECE, _path.count) % _path.count
			_add_wall(index, next, side)
			if not _path.definition.is_street:
				_add_ground_fence(index, next, side)
	root.add_child(_walls.build_node("Walls", _materials.painted()))
	root.add_child(_mesh.build_node("Fences", _materials.fence()))
	root.add_child(_posts.build("Posts", _materials.painted(), 260.0))
	return root


## How high the wall on one side stands above the edge of the road.
func wall_height() -> float:
	return OVAL_WALL if _path.definition.is_oval else STREET_WALL


## One piece of wall, if there is one here.
func _add_wall(index: int, next: int, side: float) -> void:
	var face: float = _surface.wall_face(index, side)
	if face <= 0.0:
		return
	var colour: Color = _materials.colour("wall")
	var back: float = face + _surface.wall_thickness(index, side)
	var inwards: Vector3 = MathUtils.to_world(_path.rights[index] * -side, 0.0)
	var low: Array[Vector3] = [_edge(index, side, face), _edge(next, side, face)]
	var far: Array[Vector3] = [_edge(index, side, back), _edge(next, side, back)]
	var up: Vector3 = Vector3.UP * wall_height()
	var down: Vector3 = Vector3.DOWN * 0.5
	_walls.add_quad(
			[low[0] + down, low[1] + down, low[1] + up, low[0] + up], inwards, colour
	)
	_walls.add_quad(
			[low[0] + up, low[1] + up, far[1] + up, far[0] + up], Vector3.UP, colour
	)
	_walls.add_quad(
			[far[0] + down, far[1] + down, far[1] + up, far[0] + up], -inwards, colour
	)
	_add_wall_ends(index, next, side)
	if face == _path.definition.half_width:
		var middle: float = (face + back) / 2.0
		_add_fence(
				_edge(index, side, middle) + up, _edge(next, side, middle) + up, WALL_FENCE
		)
		_add_post(index, _edge(index, side, middle) + up, WALL_FENCE)


## Close a wall where the next piece stands at another distance or is missing.
func _add_wall_ends(index: int, next: int, side: float) -> void:
	var face: float = _surface.wall_face(index, side)
	var back: float = face + _surface.wall_thickness(index, side)
	var up: Vector3 = Vector3.UP * wall_height()
	var down: Vector3 = Vector3.DOWN * 0.5
	for end: int in 2:
		var beyond: int = posmod(
				index - POINTS_PER_PIECE if end == 0 else next, _path.count
		)
		if _surface.wall_face(beyond, side) == face:
			continue
		var place: int = index if end == 0 else next
		var low: Vector3 = _edge(place, side, face)
		var far: Vector3 = _edge(place, side, back)
		var along: Vector3 = MathUtils.to_world(
				_path.forwards[index] * (end * 2 - 1), 0.0
		)
		var corners: Array[Vector3] = [low + down, far + down, far + up, low + up]
		_walls.add_quad(corners, along, _materials.colour("wall"))


## One piece of the fence round the grounds, unless another part of the track runs there.
func _add_ground_fence(index: int, next: int, side: float) -> void:
	if not (_is_fence_line(index, side) and _is_fence_line(next, side)):
		return
	var from: Vector3 = _ground_at(index, side)
	_add_fence(from, _ground_at(next, side), GROUND_FENCE)
	_add_post(index, from, GROUND_FENCE)


## A panel of wire mesh.
func _add_fence(from: Vector3, to: Vector3, height: float) -> void:
	var up: Vector3 = Vector3.UP * height
	var length: float = from.distance_to(to)
	var uvs: PackedVector2Array = [
		Vector2.ZERO,
		Vector2(length, 0.0),
		Vector2(length, height),
		Vector2(0.0, height)
	]
	var facing: Vector3 = (to - from).cross(Vector3.UP)
	_mesh.add_mapped_quad([from, to, to + up, from + up], facing, Color.WHITE, uvs)


## A fence post every few points.
func _add_post(index: int, base: Vector3, height: float) -> void:
	if index % POINTS_PER_POST == 0:
		var size := Vector3(POST_WIDTH, height, POST_WIDTH)
		_posts.add(base, size, _materials.colour("post"))


## A place beside the road, level with the road's edge.
func _edge(index: int, side: float, distance: float) -> Vector3:
	var half: float = _path.definition.half_width
	var height: float = _path.heights[index] + side * half * _path.banks[index]
	return MathUtils.to_world(_path.point_beside(index, side * distance), height)


## Where the ground fence stands beside a centreline point.
func _fence_spot(index: int, side: float) -> Vector2:
	var extra: float = _path.definition.half_width - TrackSurface.STANDARD_HALF_WIDTH
	return _path.point_beside(index, side * (TrackSurface.FENCE + extra))


## Whether the fence's place is really that far from every part of the track.
func _is_fence_line(index: int, side: float) -> bool:
	var spot: Vector2 = _fence_spot(index, side)
	var nearest: int = _path.nearest_anywhere(spot)
	var apart: float = spot.distance_to(_path.points[nearest])
	return apart > spot.distance_to(_path.points[index]) - 0.4


## The foot of the ground fence.
func _ground_at(index: int, side: float) -> Vector3:
	var spot: Vector2 = _fence_spot(index, side)
	return MathUtils.to_world(spot, _surface.height_at(spot, index) - 0.1)
