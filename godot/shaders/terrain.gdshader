// The land around the circuit: one-metre voxels, each of a kind given by the ground map.
shader_type spatial;
render_mode specular_schlick_ggx;

#include "colour.gdshaderinc"
#include "ground.gdshaderinc"

const int KINDS = 13;

uniform sampler2D ground_map : filter_nearest, repeat_disable;
uniform vec3 kind_colours[KINDS];
uniform float map_size = 2048.0;

global uniform float wetness;

varying vec2 place;

void vertex() {
	place = VERTEX.xz + NODE_POSITION_WORLD.xz;
}

void fragment() {
	float pixel = footprint(place);
	int kind = int(texture(ground_map, place / map_size + 0.5).r * 255.0 + 0.5);
	vec3 colour = kind_colours[kind];
	if (kind == 0) {
		colour = grass(place, colour, pixel);
	} else {
		colour += cell_noise(place, 1.0, pixel) * 0.045;
	}
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	if (kind == 5) {
		ROUGHNESS = 0.15;
		SPECULAR = 0.5;
	}
	ALBEDO = to_albedo(colour * (1.0 - 0.18 * wetness));
}
