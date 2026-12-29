class_name LightBalance
extends RefCounted
## Makes sunlight look the same whichever way the engine draws. The Compatibility renderer adds a
## sun with shadows to the picture as it is shown; the others add it as linear light, in which the
## same sun looks much weaker. The looks in weather.json were chosen with the first.

## Lower suns than this, as a share of overhead, would need endless energy to light the ground.
const LEAST_SLOPE = 0.1

var colour: Color
var energy: float


## Whether the engine adds light the way the looks were chosen for.
static func is_as_chosen() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


## Works out the linear sun that makes level ground as bright as the chosen one does, given the
## sun's and the sky's colours, their energies, and the sun's height in degrees.
func _init(
		sun: Color, sun_energy: float, sky: Color, sky_energy: float, height: float
) -> void:
	var slope: float = maxf(sin(deg_to_rad(height)), LEAST_SLOPE)
	var direct: Color = sun.srgb_to_linear() * sun_energy * slope
	var ambient: Color = sky.srgb_to_linear() * sky_energy
	var shown: Color = direct.linear_to_srgb() + ambient.linear_to_srgb()
	var needed: Color = (shown.srgb_to_linear() - ambient) / slope
	energy = maxf(needed.r, maxf(needed.g, needed.b))
	colour = (needed / maxf(energy, 0.0001)).linear_to_srgb()
	colour.a = 1.0
