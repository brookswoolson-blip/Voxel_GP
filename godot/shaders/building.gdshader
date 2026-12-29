// Buildings made of boxes: rows of windows every four metres on the walls, plain roofs.
shader_type spatial;

uniform float window_shade = 0.62;

varying vec3 spot;
varying vec3 facing;
varying vec3 tint;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	tint = COLOR.rgb;
}

void fragment() {
	float along = abs(facing.x) > abs(facing.z) ? spot.z : spot.x;
	float bay = 0.5 - 0.5 * cos(6.28318 * along / 4.0);
	float storey = 0.5 - 0.5 * cos(6.28318 * spot.y / 4.0);
	float pixel = max(fwidth(along), fwidth(spot.y));
	float fade = 1.0 - smoothstep(0.8, 2.5, pixel);
	float window = smoothstep(0.4, 0.5, bay) * smoothstep(0.4, 0.5, storey);
	window *= step(abs(facing.y), 0.5);
	vec3 colour = tint * mix(1.0, window_shade, mix(0.3 * step(abs(facing.y), 0.5), window, fade));
	ALBEDO = colour; // As shown on screen: see to_albedo in ground.gdshaderinc.
	ROUGHNESS = mix(0.9, 0.35, window * fade);
	SPECULAR = 0.3;
}
