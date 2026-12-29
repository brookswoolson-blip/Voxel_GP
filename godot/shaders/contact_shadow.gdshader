// A soft dark patch under a car.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

uniform float strength = 0.55;

void fragment() {
	vec2 away = abs(UV - 0.5) * 2.0;
	float edge = length(max(away - vec2(0.55), vec2(0.0))) / 0.45;
	ALBEDO = vec3(0.0);
	ALPHA = strength * (1.0 - smoothstep(0.0, 1.0, edge));
}
