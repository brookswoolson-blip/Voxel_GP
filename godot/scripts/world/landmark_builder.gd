class_name LandmarkBuilder
extends RefCounted
## Stands the models of real buildings where they are in town. Only buildings that can be seen from
## the circuit are in its places file, so nothing is loaded or worked out for any others.

const FOLDER = "res://assets/buildings"

var _circuit: Circuit
var _plan: SceneryPlan


## The mesh of a building's model.
static func load_mesh(model: String) -> Mesh:
	var scene: PackedScene = load(FOLDER.path_join(model + ".glb"))
	var root: Node = scene.instantiate()
	var found: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh
	root.free()
	return mesh


## Takes the circuit and the plan of its surroundings.
func _init(circuit: Circuit, plan: SceneryPlan) -> void:
	_circuit = circuit
	_plan = plan


## Every building as its own node, so that those out of view aren't drawn.
func build() -> Node3D:
	var root := Node3D.new()
	root.name = "Landmarks"
	for landmark: Dictionary in _plan.landmarks():
		root.add_child(_place(landmark))
	return root


## One building, turned to face its street, on the ground below its middle.
func _place(landmark: Dictionary) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = landmark["model"]
	node.mesh = load_mesh(landmark["model"])
	var place: Vector2 = _plan.centre_of(landmark)
	node.position = MathUtils.to_world(place, _circuit.ground.height_at(place))
	node.rotation.y = deg_to_rad(landmark["turn"])
	return node
