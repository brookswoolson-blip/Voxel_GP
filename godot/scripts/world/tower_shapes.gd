class_name TowerShapes
extends RefCounted
## The shapes of tall buildings: flat, stepped, domed or pointed tops.

const FOUNDATION = 4.0
const ROOF_SHADE = 0.8


## Add a tower to a mesh. corner is its north-west corner at ground level.
static func add(
		mesh: MeshBuilder, corner: Vector3, size: Vector3, colour: Color, top: String
) -> void:
	var foot: Vector3 = corner + Vector3.DOWN * FOUNDATION
	match top:
		"pyramid":
			_add_pointed(mesh, foot, size, colour, 0.9)
		"hip":
			_add_pointed(mesh, foot, size, colour, 0.95)
		"deco":
			_add_steps(mesh, foot, size, colour)
		"court":
			_add_court(mesh, foot, size, colour)
		"hall":
			_add_hall(mesh, foot, size, colour)
		_:
			mesh.add_box(foot, size + Vector3.UP * FOUNDATION, colour)


## Straight walls up to a share of the height, then a sloping roof.
static func _add_pointed(
		mesh: MeshBuilder, foot: Vector3, size: Vector3, colour: Color, share: float
) -> void:
	var walls := Vector3(size.x, size.y * share + FOUNDATION, size.z)
	mesh.add_box(foot, walls, colour)
	var inset := Vector2(size.x, size.z) * (0.45 if share < 0.92 else 0.2)
	var roof := Vector3(size.x, size.y * (1.0 - share), size.z)
	mesh.add_frustum(foot + Vector3.UP * walls.y, roof, inset, colour * ROOF_SHADE)


## Three blocks, each set back from the one below.
static func _add_steps(
		mesh: MeshBuilder, foot: Vector3, size: Vector3, colour: Color
) -> void:
	var heights: Array[float] = [0.78, 0.9, 1.0]
	for step: int in heights.size():
		var inset: float = step * 4.5
		var block := Vector3(
				size.x - inset * 2.0,
				size.y * heights[step] + FOUNDATION,
				size.z - inset * 2.0
		)
		mesh.add_box(foot + Vector3(inset, 0.0, inset), block, colour)


## A low courthouse with a clock tower in the middle.
static func _add_court(
		mesh: MeshBuilder, foot: Vector3, size: Vector3, colour: Color
) -> void:
	mesh.add_box(foot, size + Vector3.UP * FOUNDATION, colour)
	var middle := Vector3(size.x / 2.0 - 7.0, 0.0, size.z / 2.0 - 7.0)
	mesh.add_box(foot + middle, Vector3(14.0, 48.0 + FOUNDATION, 14.0), colour * 0.9)


## A long hall with a rounded roof.
static func _add_hall(
		mesh: MeshBuilder, foot: Vector3, size: Vector3, colour: Color
) -> void:
	var top: float = size.y * 0.8 + FOUNDATION
	mesh.add_box(foot, Vector3(size.x, top, size.z), colour)
	for step: int in 3:
		var inset: float = size.z * [0.08, 0.2, 0.34][step]
		var height: float = top + size.y * 0.2 * (step + 1) / 3.0
		var block := Vector3(size.x, height, size.z - inset * 2.0)
		mesh.add_box(foot + Vector3(0.0, 0.0, inset), block, colour)
