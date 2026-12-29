class_name PuffEmitter
extends CPUParticles3D
## A stream of small translucent cubes: smoke, steam, spray or sparks.


## Set up a stream: how many cubes, how long they last, how big they get and their colour.
func _init(puffs: int, seconds: float, puff_size: float, colour: Color) -> void:
	amount = puffs
	lifetime = seconds
	emitting = false
	local_coords = false
	emission_shape = EMISSION_SHAPE_BOX
	spread = 25.0
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	var box := BoxMesh.new()
	box.size = Vector3.ONE * puff_size
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = material
	mesh = box
	var fade := Gradient.new()
	fade.set_color(0, colour)
	fade.set_color(1, Color(colour, 0.0))
	color_ramp = fade
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.35))
	growth.add_point(Vector2(1.0, 1.0))
	scale_amount_curve = growth


## The way the cubes leave, how fast, and how strongly they fall (or rise, if negative).
func aim(way: Vector3, speed_from: float, speed_to: float, fall: float) -> PuffEmitter:
	direction = way
	initial_velocity_min = speed_from
	initial_velocity_max = speed_to
	gravity = Vector3.DOWN * fall
	return self


## Where on the car the cubes appear, and over how large a box.
func place(spot: Vector3, area: Vector3) -> PuffEmitter:
	position = spot
	emission_box_extents = area
	return self
