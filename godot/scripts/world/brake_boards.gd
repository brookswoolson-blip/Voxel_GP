class_name BrakeBoards
extends RefCounted
## Marker boards 150, 100 and 50 metres (or yards) before every corner that needs real braking.

const DISTANCES: Array[int] = [50, 100, 150]
const METRES_PER_YARD = 0.9144
## Corners slower than this, in m/s, get boards.
const SLOW_CORNER = 55.0
const CURVE_REACH = 8
const LEAST_CORNER = 4
## Corners closer together than this share one set of boards.
const LEAST_GAP = 230.0
const APPROACH = 165.0
const BOARD_SIZE = Vector3(1.3, 0.8, 0.06)
const LEG_HEIGHT = 0.7
const BOARD_FONT: Font = preload("res://assets/fonts/chakra_petch_bold.ttf")

var _surface: TrackSurface
var _path: TrackPath
var _corner_speeds := PackedFloat32Array()


## Takes the track's edges, which the boards stand beside.
func _init(surface: TrackSurface) -> void:
	_surface = surface
	_path = surface.path
	for bend: float in MathUtils.smooth_loop(_path.curvatures, CURVE_REACH):
		var tight: float = absf(bend)
		var speed: float = SpeedProfile.TOP_SPEED
		if tight >= 0.0001:
			speed = (0.12 + sqrt(0.0144 + 124.0 * tight)) / (2.0 * tight)
		_corner_speeds.append(speed)


## Every board: its centreline point, its distance to the side, and the number on it.
func places() -> Array[Vector3i]:
	var boards: Array[Vector3i] = []
	if _path.definition.board_unit.is_empty():
		return boards
	var unit: float = METRES_PER_YARD if _path.definition.board_unit == "yd" else 1.0
	var corners: Array[int] = _slow_corners()
	for number: int in corners.size():
		var corner: int = corners[number]
		var gap: int = posmod(corner - corners[number - 1], _path.count)
		if corners.size() > 1 and gap * _path.spacing < LEAST_GAP:
			continue
		var clear: int = _clear_approach(corner, unit)
		for distance: int in DISTANCES:
			var back: int = roundi(distance * unit / _path.spacing)
			if back + CURVE_REACH > clear:
				break
			var index: int = posmod(corner - back, _path.count)
			boards.append(Vector3i(index, _side_for(corner, index), distance))
	return boards


## All boards as one node.
func build() -> Node3D:
	var root := Node3D.new()
	root.name = "BrakeBoards"
	for place: Vector3i in places():
		root.add_child(_build_board(place))
	return root


## The points where slow corners begin.
func _slow_corners() -> Array[int]:
	var corners: Array[int] = []
	for index: int in _path.count:
		if (
				_corner_speeds[index] >= SLOW_CORNER
				or _corner_speeds[index - 1] < SLOW_CORNER
		):
			continue
		var length: int = 0
		while (
				length < 12 and _corner_speeds[(index + length) % _path.count] < SLOW_CORNER
		):
			length += 1
		if length >= LEAST_CORNER:
			corners.append(index)
	return corners


## How many points before a corner are free of other slow corners.
func _clear_approach(corner: int, unit: float) -> int:
	var needed: int = roundi(APPROACH * unit / _path.spacing)
	var clear: int = 0
	while clear < needed:
		if _corner_speeds[posmod(corner - clear - 1, _path.count)] < SLOW_CORNER:
			break
		clear += 1
	return clear


## The outside of a corner, unless the pit wall is there.
func _side_for(corner: int, index: int) -> int:
	var bend: float = 0.0
	for step: int in 30:
		bend += _path.curvatures[(corner + step) % _path.count]
	var side: int = -1 if bend > 0.0 else 1
	return -side if _path.definition.pit_side(index, _path.count) == side else side


## One board on two legs, facing the cars; on street circuits it stands on the wall.
func _build_board(place: Vector3i) -> Node3D:
	var is_street: bool = _path.definition.is_street
	var away: float = _path.definition.half_width + (0.8 if is_street else 3.4)
	var spot: Vector2 = _path.point_beside(place.x, place.y * away)
	var height: float = _path.road_height(spot, place.x)
	height += BarrierBuilder.STREET_WALL if is_street else 0.0
	var board := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = BOARD_SIZE
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.95, 0.95, 0.93)
	box.material = white
	board.mesh = box
	board.position = MathUtils.to_world(spot, height + LEG_HEIGHT + BOARD_SIZE.y / 2.0)
	board.rotation.y = -_path.headings[place.x]
	board.add_child(_build_label(str(place.z)))
	for side: float in [-0.5, 0.5]:
		board.add_child(_build_leg(side))
	return board


## The number on a board.
func _build_label(text: String) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = BOARD_FONT
	label.font_size = 96
	label.pixel_size = 0.006
	label.modulate = Color(0.07, 0.07, 0.07)
	label.outline_size = 0
	label.position.z = BOARD_SIZE.z / 2.0 + 0.01
	return label


## A leg of a board.
func _build_leg(side: float) -> MeshInstance3D:
	var leg := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.08, LEG_HEIGHT, 0.06)
	leg.mesh = box
	leg.position = Vector3(side, -(BOARD_SIZE.y + LEG_HEIGHT) / 2.0, 0.0)
	return leg
