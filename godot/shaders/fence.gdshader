// Wire mesh: diamonds close up, an even haze further away. UV is in metres along and up.
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;

#include "colour.gdshaderinc"

const vec3 WIRE = vec3(0.5, 0.52, 0.54);

void fragment() {
	vec2 turned = vec2(UV.x + UV.y, UV.x - UV.y) * 8.0;
	float pixel = max(fwidth(turned.x), fwidth(turned.y));
	vec2 apart = abs(fract(turned) - 0.5);
	float wire = 1.0 - smoothstep(0.05, 0.05 + pixel, min(apart.x, apart.y));
	ALBEDO = to_albedo(WIRE);
	ROUGHNESS = 0.8;
	ALPHA = mix(wire * 0.7, 0.22, smoothstep(0.3, 1.0, pixel));
}
