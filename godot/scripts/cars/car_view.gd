class_name CarView
extends Node3D
## Draws one car: body, wheels, brake lights, dents and the shadow under it.

const CAR_SHADER: Shader = preload("res://shaders/car.gdshader")
const SHADOW_SHADER: Shader = preload("res://shaders/contact_shadow.gdshader")
const FRONT_AXLE = 1
const MOST_STEER = 0.45

var car: CarState

var _library: CarModelLibrary
var _paint := ShaderMaterial.new()
var _body := MeshInstance3D.new()
## The four wheels' steering pivots, each holding the turning wheel: rear left, rear right,
## front left, front right.
var _pivots: Array[Node3D] = []
var _parts: Array[Node3D] = []
var _dent_task: int = -1


## Puts together the parts of a car from the shared models.
func _init(car_state: CarState, library: CarModelLibrary) -> void:
	car = car_state
	_library = library
	_paint.shader = CAR_SHADER
	var colour: Color = car.entry.colour()
	_paint.set_shader_parameter("paint", Vector3(colour.r, colour.g, colour.b))
	_body.mesh = library.body_mesh(car.spec.model)
	_body.material_override = _paint
	add_child(_body)
	_parts.append(_body)
	_add_shadow()
	for axle: int in 2:
		for side: int in [-1, 1]:
			_add_wheel(axle, side)


## Waits for a dent that is still being hammered in.
func _exit_tree() -> void:
	if _dent_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_dent_task)
		_dent_task = -1


## Put everything where the car is now.
func follow() -> void:
	position = MathUtils.to_world(car.position, car.height)
	rotation = Vector3(car.pitch, -car.heading, -car.roll)
	_paint.set_shader_parameter("braking", 1.0 if car.is_braking else 0.0)
	var turned: float = fposmod(car.travelled / car.spec.wheel_radius, TAU)
	for number: int in _pivots.size():
		var is_right: bool = number % 2 == 1
		var steer: float = -car.steer * MOST_STEER / (1.0 + absf(car.speed) / 25.0)
		if number / 2 != FRONT_AXLE:
			steer = 0.0
		_pivots[number].rotation.y = steer + (0.0 if is_right else PI)
		_pivots[number].get_child(0).rotation.x = -turned if is_right else turned


## Reshape the body after a hit, in the background.
func update_dents() -> void:
	if car.dents.is_empty():
		_body.mesh = _library.body_mesh(car.spec.model)
		return
	if _dent_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_dent_task)
	var whole: CarMeshData = _library.body(car.spec.model)
	var shaper := DentShaper.new(car.spec, car.dents.duplicate())
	_dent_task = WorkerThreadPool.add_task(
			func() -> void: _show_body.call_deferred(shaper.shape(whole).to_mesh())
	)


## Hide the car's own parts, for its driver's view, but not what it throws up.
func set_body_visible(shown: bool) -> void:
	for part: Node3D in _parts:
		part.visible = shown


## Swap in a new body mesh.
func _show_body(mesh: ArrayMesh) -> void:
	_body.mesh = mesh


## A soft shadow that grounds the car even without direct sun.
func _add_shadow() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(car.spec.half_width * 2.5, car.spec.length * 1.15)
	var material := ShaderMaterial.new()
	material.shader = SHADOW_SHADER
	plane.material = material
	var shadow := MeshInstance3D.new()
	shadow.mesh = plane
	shadow.position.y = 0.03
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	_parts.append(shadow)


## One wheel on its steering pivot. The model's outer face looks right, so left wheels are turned.
func _add_wheel(axle: int, side: int) -> void:
	var spec: CarSpec = car.spec
	var pivot := Node3D.new()
	var across: float = (spec.wheel_sides.x + spec.wheel_sides.y) / 2.0
	pivot.position = Vector3(side * across, spec.wheel_radius, -spec.axles[axle])
	var wheel := MeshInstance3D.new()
	wheel.mesh = _library.wheel_mesh(spec.model)
	wheel.material_override = _paint
	pivot.add_child(wheel)
	add_child(pivot)
	_pivots.append(pivot)
	_parts.append(pivot)
