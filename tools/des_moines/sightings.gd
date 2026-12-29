extends SceneTree
## Counts how large each Des Moines landmark is ever seen from the circuit, so that buildings
## nobody can see are left out of buildings.json. It needs a display. Run it in godot/ with:
## godot --path . --resolution 512x512 -s ../tools/des_moines/sightings.gd

## Metres between the places it looks from.
const STEP = 20
const EYE_HEIGHTS: Array[float] = [1.0, 4.5]
## The amount of red that stands for each landmark: from the first one's, in steps.
const FIRST_RED = 40
const RED_STEP = 10

var _camera := Camera3D.new()
var _most: Dictionary[int, int] = {}
var _total: Dictionary[int, int] = {}


## Starts once the engine is ready.
func _init() -> void:
	_run()


## Look round from everywhere on the circuit and print what was seen.
func _run() -> void:
	await process_frame
	var catalog: RefCounted = load("res://scripts/track/track_catalog.gd").new()
	var circuit: RefCounted = load("res://scripts/race/circuit.gd").new(catalog.find("dsm"))
	var line: PackedFloat32Array = load("res://scripts/drivers/racing_line.gd").from_bends(
			circuit.path
	)
	var world: Node3D = load("res://scripts/world/world_builder.gd").new(circuit, line).build()
	root.add_child(world)
	root.msaa_3d = Viewport.MSAA_DISABLED
	_paint(world)
	_camera.fov = 90.0
	_camera.far = 2600.0
	root.add_child(_camera)
	for index: int in range(0, circuit.path.count, STEP):
		await _look_round(circuit.path, index)
	var landmarks: Array[Node] = world.get_node("Landmarks").get_children()
	for number: int in landmarks.size():
		print("%-24s most pixels at once %6d, in all %8d" % [
			landmarks[number].name, _most.get(number, 0), _total.get(number, 0),
		])
	quit()


## Everything black, except for a flat colour of its own on each landmark.
func _paint(world: Node3D) -> void:
	for node: Node in world.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).material_override = _flat(Color.BLACK)
	(world.find_child("Fences", true, false) as Node3D).hide()
	var landmarks: Array[Node] = world.get_node("Landmarks").get_children()
	for number: int in landmarks.size():
		var colour: Color = Color8(FIRST_RED + number * RED_STEP, 255, 0)
		(landmarks[number] as GeometryInstance3D).material_override = _flat(colour)


## A material of one colour that no light changes.
func _flat(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


## Look all four ways from one place at both heights.
func _look_round(path: RefCounted, index: int) -> void:
	for height: float in EYE_HEIGHTS:
		var place: Vector2 = path.points[index]
		_camera.position = Vector3(place.x, path.heights[index] + height, place.y)
		for quarter: int in 4:
			_camera.rotation = Vector3(0.35, quarter * PI / 2.0, 0.0)
			await RenderingServer.frame_post_draw
			_count(root.get_texture().get_image())


## Count the pixels of each landmark in a picture.
func _count(picture: Image) -> void:
	picture.convert(Image.FORMAT_RGB8)
	var bytes: PackedByteArray = picture.get_data()
	var seen: Dictionary[int, int] = {}
	for at_byte: int in range(0, bytes.size(), 3):
		if bytes[at_byte + 1] > 200:
			var number: int = roundi(float(bytes[at_byte] - FIRST_RED) / RED_STEP)
			seen[number] = seen.get(number, 0) + 1
	for number: int in seen:
		_most[number] = maxi(_most.get(number, 0), seen[number])
		_total[number] = _total.get(number, 0) + seen[number]
