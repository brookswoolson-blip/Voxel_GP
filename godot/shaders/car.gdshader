// A car's body. The colour's alpha says what a part is: paint takes the car's own colour, lights
// glow under braking, shiny parts reflect, and the rest is dull.
shader_type spatial;

uniform vec3 paint = vec3(0.8);
uniform float braking : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	bool is_paint = COLOR.a > 0.75;
	bool is_light = COLOR.a > 0.4 && !is_paint;
	bool is_shiny = COLOR.a > 0.1 && !is_light && !is_paint;
	vec3 colour = is_paint ? COLOR.rgb * paint : COLOR.rgb;
	if (is_light) {
		vec3 glow = min(colour * 1.6 + vec3(0.05, 0.08, 0.08), vec3(1.0));
		colour = mix(colour, glow, braking);
		EMISSION = glow * vec3(0.7, 0.15, 0.15) * braking;
	}
	// As shown on screen: see to_albedo in ground.gdshaderinc.
	ALBEDO = colour;
	ROUGHNESS = is_paint ? 0.4 : (is_shiny ? 0.12 : 0.85);
	SPECULAR = is_paint || is_shiny ? 0.5 : 0.2;
}
