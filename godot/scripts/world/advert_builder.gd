class_name AdvertBuilder
extends RefCounted
## Puts up the sponsors' billboards and banners round a circuit. Signs with the same picture share
## one mesh.

const BILLBOARD_SIGHT = 900.0
const BANNER_SIGHT = 500.0
## All in voxels, like the pictures.
const FRAME_WIDTH = 2.0
const FRAME_DEPTH = 3.0
const BOARD_DEPTH = 4.0
const BANNER_DEPTH = 0.5
const LEG_WIDTH = 5.0
## Legs go this many metres below the ground, which may slope.
const ROOT_DEPTH = 3.0

var _surface: TrackSurface
var _list: AdvertList
var _materials: WorldMaterials
var _signs: Dictionary[String, AdvertMesher] = {}
var _meshes: Dictionary[String, ArrayMesh] = {}
var _frames := MeshBuilder.new()


## Takes the circuit and the materials to build with.
func _init(circuit: Circuit, materials: WorldMaterials) -> void:
	_surface = circuit.surface
	_list = AdvertList.new(circuit.definition)
	_materials = materials


## Every advert as its own node, and one more for all their frames and legs.
func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Adverts"
	var billboards := BillboardPlanner.new(_surface, _list.data["billboards"])
	_put_up(root, billboards.places(), "billboards")
	var banners := BannerPlanner.new(_surface, _list.data["banners"])
	_put_up(root, banners.places(), "banners")
	root.add_child(_frames.build_node("Frames", _materials.painted()))
	return root


## Give each place the next picture.
func _put_up(root: Node3D, places: Array[AdvertPlace], kind: String) -> void:
	var pictures: Array[String] = _list.pictures(kind)
	for number: int in places.size():
		root.add_child(_hang(places[number], pictures[number % pictures.size()]))


## One advert, with what holds it.
func _hang(place: AdvertPlace, picture: String) -> MeshInstance3D:
	if not _signs.has(picture):
		_signs[picture] = AdvertMesher.new(picture)
		_meshes[picture] = _signs[picture].build()
	var node := MeshInstance3D.new()
	node.mesh = _meshes[picture]
	node.transform = place.transform.scaled_local(Vector3.ONE * place.voxel_size)
	node.visibility_range_end = BILLBOARD_SIGHT if place.is_billboard else BANNER_SIGHT
	var back := MeshBuilder.new()
	var size := Vector2(_signs[picture].size())
	if place.is_billboard:
		_add_stand(back, size, _list.data["billboards"]["foot"] / place.voxel_size)
	else:
		var colour: Color = _signs[picture].board_colour
		var corner := Vector3(-size.x / 2.0, 0.0, -BANNER_DEPTH)
		back.add_box(corner, Vector3(size.x, size.y, BANNER_DEPTH * 0.9), colour)
	_frames.add_mesh(back, node.transform)
	return node


## The board behind a billboard's picture, the frame round it and its legs.
func _add_stand(back: MeshBuilder, size: Vector2, foot: float) -> void:
	var frame: Color = JsonFile.to_colour(_list.data["frame"])
	var half: float = size.x / 2.0
	var wide: float = size.x + 2.0 * FRAME_WIDTH
	var deep: float = BOARD_DEPTH + FRAME_DEPTH
	var left: float = -half - FRAME_WIDTH
	var board := Vector3(size.x, size.y, BOARD_DEPTH - 0.1)
	back.add_box(Vector3(-half, 0.0, -BOARD_DEPTH), board, frame)
	for low: float in [-FRAME_WIDTH, size.y]:
		var bar := Vector3(wide, FRAME_WIDTH, deep)
		_add_bar(back, Vector3(left, low, -BOARD_DEPTH), bar, frame)
	for side: float in [left, half]:
		var post := Vector3(FRAME_WIDTH, size.y, deep)
		back.add_box(Vector3(side, 0.0, -BOARD_DEPTH), post, frame)
	_add_legs(back, size, foot)


## A bar of the frame that is closed underneath too, because drivers look up at it.
func _add_bar(back: MeshBuilder, corner: Vector3, size: Vector3, colour: Color) -> void:
	back.add_box(corner, size, colour)
	var across := Vector3(size.x, 0.0, 0.0)
	var forward := Vector3(0.0, 0.0, size.z)
	var under: PackedVector3Array = [
		corner, corner + across, corner + across + forward, corner + forward
	]
	back.add_quad(under, Vector3.DOWN, colour)


## Two legs behind the board, from its top down into the ground.
func _add_legs(back: MeshBuilder, size: Vector2, foot: float) -> void:
	var colour: Color = JsonFile.to_colour(_list.data["post"])
	var root: float = foot * (1.0 + ROOT_DEPTH / _list.data["billboards"]["foot"])
	for side: float in [-0.3, 0.3]:
		var corner := Vector3(
				side * size.x - LEG_WIDTH / 2.0, -root, -BOARD_DEPTH - LEG_WIDTH
		)
		back.add_box(corner, Vector3(LEG_WIDTH, root + size.y * 0.9, LEG_WIDTH), colour)
