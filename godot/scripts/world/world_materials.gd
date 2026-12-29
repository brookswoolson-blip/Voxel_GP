class_name WorldMaterials
extends RefCounted
## The materials and colours the circuit and its surroundings are drawn with.

const COLOURS_PATH = "res://data/scenery/colours.json"
const TERRAIN_SHADER: Shader = preload("res://shaders/terrain.gdshader")
const ROAD_SHADER: Shader = preload("res://shaders/road.gdshader")
const BUILDING_SHADER: Shader = preload("res://shaders/building.gdshader")
const FENCE_SHADER: Shader = preload("res://shaders/fence.gdshader")

var colours: Dictionary

var _theme: Dictionary


## Colour channels from 0 to 1 as the ground shaders take them.
static func to_vector(channels: Array) -> Vector3:
	return Vector3(channels[0], channels[1], channels[2]) / 255.0


## Makes the materials that suit the circuit's theme.
func _init(theme: Dictionary) -> void:
	colours = JsonFile.read(COLOURS_PATH)
	_theme = theme


## One of the scenery colours by name.
func colour(colour_name: String) -> Color:
	return JsonFile.to_colour(colours[colour_name])


## A flat material that takes its colour from each corner or box.
func painted() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.95
	material.metallic_specular = 0.15
	return material


## The land, drawn from a ground map.
func terrain(ground_map: GroundMap) -> ShaderMaterial:
	var kinds := PackedVector3Array([to_vector(_theme["grass"])])
	for kind_name: String in GroundMap.Kind.keys().slice(1):
		kinds.append(to_vector(colours["ground"][kind_name.to_lower()]))
	var material := ShaderMaterial.new()
	material.shader = TERRAIN_SHADER
	material.set_shader_parameter("ground_map", ground_map.texture())
	material.set_shader_parameter("kind_colours", kinds)
	return material


## The road of a circuit.
func road(path: TrackPath) -> ShaderMaterial:
	var beside: Array = (
			colours["ground"]["lot"] if path.definition.is_street else _theme["grass"]
	)
	var material := ShaderMaterial.new()
	material.shader = ROAD_SHADER
	material.set_shader_parameter("half_width", path.definition.half_width)
	material.set_shader_parameter("lap_length", path.length)
	material.set_shader_parameter("grass_colour", to_vector(beside))
	material.set_shader_parameter(
			"gravel_colour", to_vector(colours["ground"]["gravel"])
	)
	return material


## Buildings with windows.
func building() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BUILDING_SHADER
	return material


## Wire mesh.
func fence() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FENCE_SHADER
	return material
