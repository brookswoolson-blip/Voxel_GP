extends GutTest
## Checks the models of real buildings and where they stand.

## The turn of downtown's streets against east and west, in degrees.
const STREET_TURN = 15.75

var _circuit: Circuit
var _plan: SceneryPlan
var _builder: LandmarkBuilder
var _root: Node3D


func before_all() -> void:
	_circuit = Fixtures.circuit("dsm")
	_plan = SceneryPlan.new(_circuit.path)
	_builder = LandmarkBuilder.new(_circuit, _plan)
	_root = _builder.build()


func after_all() -> void:
	_root.free()


func test_every_landmark_has_a_model() -> void:
	assert_eq(_root.get_child_count(), _plan.landmarks().size())
	assert_gt(_root.get_child_count(), 15)
	for node: MeshInstance3D in _root.get_children():
		assert_gt(node.mesh.get_aabb().size.y, 15.0, node.name)


func test_nothing_is_made_of_unseen_models() -> void:
	for file_name: String in DirAccess.get_files_at(LandmarkBuilder.FOLDER):
		if file_name.get_extension() == "glb":
			assert_true(_root.has_node(file_name.get_basename()), file_name)
	assert_false(_root.has_node("the_barbican"))


func test_buildings_are_at_their_real_places() -> void:
	# Metres east and north of 41.5865 N, 93.6255 W, measured on a map.
	var known: Dictionary[String, Vector2] = {
		"801_grand": Vector2(-259.4, 107.0),
		"american_republic": Vector2(17.1, 396.2),
	}
	for model: String in known:
		var node: MeshInstance3D = _root.get_node(model)
		var place := Vector2(node.position.x, node.position.z)
		var layout: Vector2 = _circuit.path.to_layout(place)
		assert_almost_eq(layout, known[model], Vector2.ONE * 0.5, model)


func test_fronts_face_their_streets() -> void:
	var front: Vector3 = (_root.get_node("801_grand") as Node3D).basis.z
	var turned: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(STREET_TURN))
	assert_almost_eq(front, turned, Vector3.ONE * 0.001, "along Grand Avenue")
	# North of High Street the streets run due east and west.
	var level: Vector3 = (_root.get_node("american_republic") as Node3D).basis.z
	assert_almost_eq(level, Vector3.BACK, Vector3.ONE * 0.001)


func test_tallest_is_801_grand() -> void:
	var tallest: String = ""
	var most: float = 0.0
	for node: MeshInstance3D in _root.get_children():
		var height: float = node.mesh.get_aabb().end.y
		if height > most:
			most = height
			tallest = node.name
	assert_eq(tallest, "801_grand")
	assert_almost_eq(most, 192.0, 2.0)


func test_ruan_center_has_no_red_lights_by_day() -> void:
	# The tubes along its edges are lit at night only. The sign over the entrance is a duller red.
	var texture: Texture2D = load(LandmarkBuilder.FOLDER.path_join("ruan_center.png"))
	var picture: Image = texture.get_image()
	picture.decompress()
	var most: float = 0.0
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			var colour: Color = picture.get_pixel(x, y)
			most = maxf(most, colour.r - maxf(colour.g, colour.b))
	assert_between(most, 0.05, 0.4)


func test_ruan_center_has_no_slot_in_its_walls() -> void:
	var mesh: Mesh = (_root.get_node("ruan_center") as MeshInstance3D).mesh
	var arrays: Array = mesh.surface_get_arrays(0)
	var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var end_wall: float = mesh.get_aabb().end.x
	var inside: int = 0
	for index: int in corners.size():
		var corner: Vector3 = corners[index]
		var is_tower_edge: bool = absf(corner.z) > 10.0 and corner.y > 100.0
		if (
				is_tower_edge
				and absf(normals[index].x) > 0.9
				and absf(corner.x) < end_wall - 0.1
		):
			inside += 1
	assert_eq(inside, 0, "walls facing along the front, away from its two ends")


func test_no_landmark_touches_the_circuit() -> void:
	for node: MeshInstance3D in _root.get_children():
		var middle := Vector2(node.position.x, node.position.z)
		var size: Vector3 = node.mesh.get_aabb().size
		var nearest: int = _circuit.path.nearest_anywhere(middle)
		var apart: float = middle.distance_to(_circuit.path.points[nearest])
		assert_gt(apart, minf(size.x, size.z) / 2.0 + 8.0, node.name)


func test_circuits_without_landmarks() -> void:
	var circuit: Circuit = Fixtures.circuit("sp")
	var plan := SceneryPlan.new(circuit.path)
	var root: Node3D = autofree(LandmarkBuilder.new(circuit, plan).build())
	assert_eq(root.get_child_count(), 0)


func test_performance_of_building() -> void:
	var work: Callable = func() -> void: _builder.build().free()
	assert_lt(Fixtures.time_ms(work), 100.0, "all landmarks")
	var corners: int = 0
	for node: MeshInstance3D in _root.get_children():
		corners += (node.mesh as ArrayMesh).surface_get_array_len(0)
	assert_lt(corners, 40000, "corners to draw")
