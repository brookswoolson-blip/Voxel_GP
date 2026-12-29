class_name SkyView
extends Node3D
## The sky, the haze and the sun, kept in step with the weather.

const SKY_SHADER: Shader = preload("res://shaders/sky.gdshader")
const STOPS = 6
## The weather moves slowly, so the look is worked out only this often, in seconds.
const UPDATE_PAUSE = 0.5
const HAZE_FROM = 200.0
const HAZE_TO = 860.0
const SHADOW_DISTANCE = 90.0

var _palette := SkyPalette.new()
var _environment := Environment.new()
var _sky_material := ShaderMaterial.new()
var _sun := DirectionalLight3D.new()
var _until_update: float = 0.0


## Sets up the sky, the sun and the haze.
func _init() -> void:
	name = "Sky"
	_sky_material.shader = SKY_SHADER
	_environment.background_mode = Environment.BG_SKY
	_environment.sky = Sky.new()
	_environment.sky.sky_material = _sky_material
	_environment.sky.radiance_size = Sky.RADIANCE_SIZE_64
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_sky_affect = 0.0
	var world_environment := WorldEnvironment.new()
	world_environment.environment = _environment
	add_child(world_environment)
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = SHADOW_DISTANCE
	_sun.shadow_blur = 1.5
	add_child(_sun)


## Follow the weather as time passes.
func follow(weather: Weather, delta: float) -> void:
	_until_update -= delta
	if _until_update <= 0.0:
		_until_update = UPDATE_PAUSE
		show_weather(weather)


## Take on the look of the weather now.
func show_weather(weather: Weather) -> void:
	var time: float = weather.time_of_day
	var cloud: float = weather.cloud
	var stops := PackedColorArray()
	for number: int in STOPS:
		stops.append(_palette.sky(float(number) / (STOPS - 1), time, cloud))
	_sky_material.set_shader_parameter("stops", stops)
	var murk: float = maxf(
			clampf(weather.rain / Weather.STEADY_RAIN, 0.0, 1.3), cloud * 0.25
	)
	_environment.fog_light_color = _palette.haze(time, cloud)
	_environment.fog_depth_begin = maxf(35.0, HAZE_FROM - 145.0 * murk)
	_environment.fog_depth_end = maxf(420.0, HAZE_TO - 340.0 * murk)
	_show_light(time, cloud)
	RenderingServer.global_shader_parameter_set("wetness", weather.wetness)


## Set the light from the sky and the sun.
func _show_light(time: float, cloud: float) -> void:
	var ambient: Color = _palette.ambient(time, cloud)
	var ambient_energy: float = _palette.light_figure("ambient_energy", time, cloud)
	var sunlight: Color = _palette.sunlight(time, cloud)
	var energy: float = _palette.light_figure("energy", time, cloud)
	var height: float = _palette.light_figure("height", time, cloud)
	if not LightBalance.is_as_chosen():
		var balance := LightBalance.new(
				sunlight, energy, ambient, ambient_energy, height
		)
		sunlight = balance.colour
		energy = balance.energy
	_environment.ambient_light_color = ambient
	_environment.ambient_light_energy = ambient_energy
	_sun.light_color = sunlight
	_sun.light_energy = energy
	_sun.rotation_degrees = Vector3(-height, 35.0, 0.0)
