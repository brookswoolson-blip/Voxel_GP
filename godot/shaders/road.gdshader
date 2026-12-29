// The road and its edges: asphalt, white lines, kerbs, the start line, then gravel, tarmac or
// grass. UV holds the distance along the lap and to the right of the centreline, in metres.
shader_type spatial;
render_mode specular_schlick_ggx;

#include "colour.gdshaderinc"
#include "ground.gdshaderinc"

uniform float half_width = 6.0;
uniform float lap_length = 4000.0;
uniform float curb_edge = 7.7;
uniform vec3 grass_colour;
uniform vec3 gravel_colour;

global uniform float wetness;

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

// Asphalt: grain, mottling, repair patches, paving seams and rubber on the racing line.
float asphalt(vec2 spot, float side, float line, float pixel) {
	float shade = 0.341 + cell_noise(spot, 0.0625, pixel) * 0.05;
	shade += (smooth_noise(spot) - 0.5) * 0.024 + (smooth_noise(spot * 0.4) - 0.5) * 0.02;
	shade -= smoothstep(0.62, 0.67, smooth_noise(spot * 0.18)) * 0.02;
	float off_line = side - line;
	float rubber = clamp(1.0 - off_line * off_line * 0.5, 0.0, 1.0);
	float seam = 1.0 - smoothstep(0.03, 0.03 + max(0.04, pixel), abs(abs(side) - half_width * 0.34));
	return shade - rubber * rubber * 0.05 - seam * 0.03 * min(1.0, 0.12 / pixel);
}

// Red and white blocks three metres long, with ridges across them.
vec3 curb(float along, float pixel) {
	float block = abs(fract(along / 6.0) - 0.5) * 6.0 - 1.5;
	float red = smoothstep(-pixel, pixel, block);
	float ridge = sin(along * 12.566) * 0.02 * (1.0 - smoothstep(0.1, 0.25, pixel));
	return mix(vec3(0.9, 0.89, 0.863), vec3(0.753, 0.204, 0.22), red) + ridge;
}

// What lies beyond the white line.
vec3 roadside(vec2 uv, vec4 marks, float pixel) {
	float side = abs(uv.y);
	float beyond = uv.y < 0.0 ? marks.g : marks.b;
	vec3 colour = grass(place, grass_colour, pixel);
	if (beyond > 0.75) {
		colour = vec3(0.345, 0.353, 0.365) + cell_noise(place, 1.0, pixel) * 0.03;
	} else if (beyond > 0.25 && side > curb_edge) {
		colour = gravel_colour + cell_noise(place, 1.0, pixel) * 0.045;
	}
	float on_curb = marks.r * (1.0 - step(curb_edge, side));
	return on_curb > 0.5 ? curb(uv.x, pixel) : colour;
}

void fragment() {
	float pixel = max(footprint(place), 0.001);
	float edge = max(fwidth(UV.y), 0.001);
	float side = abs(UV.y);
	float line = (COLOR.a - 0.5) * 20.0;
	vec3 tar = vec3(asphalt(place, UV.y, line, pixel)) + vec3(0.0, 0.006, 0.016);
	float puddle = smoothstep(0.55, 0.8, smooth_noise(place * 0.25)) * wetness;
	tar *= 1.0 - 0.3 * wetness;
	float from_start = min(UV.x, lap_length - UV.x);
	if (from_start < 2.0) {
		tar = vec3(mix(0.1, 0.94, mod(floor(UV.x * 1.5) + floor(UV.y * 1.5 + 100.0), 2.0)));
	}
	float inner = half_width - 0.6;
	float painted = smoothstep(inner - edge, inner + edge, side);
	vec3 colour = mix(tar, vec3(0.918), painted);
	float outside = smoothstep(half_width - edge, half_width + edge, side);
	colour = mix(colour, roadside(UV, COLOR, pixel), outside);
	ALBEDO = to_albedo(colour);
	float on_road = 1.0 - outside;
	ROUGHNESS = mix(0.92, mix(0.45, 0.12, puddle), wetness * on_road);
	SPECULAR = mix(0.12, 0.5, wetness * on_road);
}
