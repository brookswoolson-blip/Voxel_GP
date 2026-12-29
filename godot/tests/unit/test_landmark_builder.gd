extends GutTest
## Checks the models of real buildings and where they stand.

const STREETS_OF: Dictionary[String, Rect2] = {
	# The blocks the buildings really stand on, between the layout's streets.
	"801_grand": Rect2(-830, 315, 100, 105),
	"ruan_center": Rect2(-630, 210, 100, 105),
	"equitable_building": Rect2(-630, 105, 100, 105),
	"financial_center": Rect2(-630, 0, 100, 105),
	"marriott": Rect2(-730, 210, 100, 105),
	"the_plaza": Rect2(-330, 0, 100, 105),
	"american_republic": Rect2(-530, 620, 100, 90),
}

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


func test_buildings_are_on_their_own_blocks() -> void:
	for model: String in STREETS_OF:
		var node: MeshInstance3D = _root.get_node(model)
		var place := Vector2(node.position.x, node.position.z)
		assert_true(STREETS_OF[model].has_point(_circuit.path.to_layout(place)), model)


func test_fronts_face_their_streets() -> void:
	var south: Vector3 = (_root.get_node("801_grand") as Node3D).basis.z
	assert_almost_eq(south, Vector3.BACK, Vector3.ONE * 0.001)
	var west: Vector3 = (_root.get_node("des_moines_building") as Node3D).basis.z
	assert_almost_eq(west, Vector3.LEFT, Vector3.ONE * 0.001)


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


func test_no_landmark_touches_the_circuit_or_another() -> void:
	var city := CityBuilder.new(_circuit, _plan)
	var places: Array[Rect2] = _builder.footprints(_root)
	for number: int in places.size():
		var name_of: String = _root.get_child(number).name
		assert_true(city.is_clear_of_road(places[number]), name_of)
		for other: int in number:
			assert_false(places[number].intersects(places[other]), name_of)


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
