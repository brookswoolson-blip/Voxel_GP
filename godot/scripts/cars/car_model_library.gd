class_name CarModelLibrary
extends RefCounted
## The voxel models of the cars, turned into quads and meshes once and then shared.

const FOLDER = "res://assets/cars"

var _bodies: Dictionary[String, CarMeshData] = {}
var _body_meshes: Dictionary[String, ArrayMesh] = {}
var _wheel_meshes: Dictionary[String, ArrayMesh] = {}
var _lock := Mutex.new()


## Get the models of some cars ready, several at once in the background; waits until all are done.
func prepare(specs: Array[CarSpec]) -> void:
	var wanted: Array[String] = []
	for spec: CarSpec in specs:
		if spec.model not in wanted and not _bodies.has(spec.model):
			wanted.append(spec.model)
	if wanted.is_empty():
		return
	var work: Callable = func(number: int) -> void: _build(wanted[number])
	# High priority, because the pool runs other tasks on a third of its threads only.
	var group: int = WorkerThreadPool.add_group_task(work, wanted.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(group)


## The quads of a car's body, for denting.
func body(model: String) -> CarMeshData:
	_need(model)
	return _bodies[model]


## A car's body undamaged.
func body_mesh(model: String) -> ArrayMesh:
	_need(model)
	return _body_meshes[model]


## One of a car's wheels.
func wheel_mesh(model: String) -> ArrayMesh:
	_need(model)
	return _wheel_meshes[model]


## Build a model that nobody asked for in advance.
func _need(model: String) -> void:
	if not _bodies.has(model):
		_build(model)


## Read and mesh one model.
func _build(model: String) -> void:
	var file: String = FOLDER.path_join(model)
	var body_data: CarMeshData = VoxelMesher.build_body(
			VoxModel.load_file(file + ".vox")
	)
	var wheel: CarMeshData = VoxelMesher.build_wheel(
			VoxModel.load_file(file + "_wheel.vox")
	)
	var body_shape: ArrayMesh = body_data.to_mesh()
	var wheel_shape: ArrayMesh = wheel.to_mesh()
	_lock.lock()
	_bodies[model] = body_data
	_body_meshes[model] = body_shape
	_wheel_meshes[model] = wheel_shape
	_lock.unlock()
