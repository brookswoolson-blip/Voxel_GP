// Ground textures shared by the terrain and the road, worked out from the position on the map.

// A repeatable value from 0 to 1 for a whole-numbered cell.
float cell_hash(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// The size of one screen pixel on the ground, in metres.
float footprint(vec2 place) {
	vec2 size = fwidth(place);
	return max(size.x, size.y);
}

// Cells of random brightness, -0.5 to 0.5, that fade out before they get too small to see.
float cell_noise(vec2 place, float cell_size, float pixel) {
	float fade = 1.0 - smoothstep(0.35, 1.1, pixel / cell_size);
	return fade <= 0.0 ? 0.0 : (cell_hash(floor(place / cell_size)) - 0.5) * fade;
}

// Smooth noise from 0 to 1.
float smooth_noise(vec2 place) {
	vec2 cell = floor(place);
	vec2 part = place - cell;
	part = part * part * (3.0 - 2.0 * part);
	float near = mix(cell_hash(cell), cell_hash(cell + vec2(1.0, 0.0)), part.x);
	float far = mix(cell_hash(cell + vec2(0.0, 1.0)), cell_hash(cell + vec2(1.0, 1.0)), part.x);
	return mix(near, far, part.y);
}

// Mown grass: one-metre voxels of slightly different green, in diagonal mowing stripes.
vec3 grass(vec2 place, vec3 base, float pixel) {
	float stripe = step(0.5, fract((place.x + place.y) / 16.0)) * 0.03;
	float blades = cell_noise(place, 0.125, pixel) * 0.05;
	float voxels = cell_noise(place, 1.0, pixel) + 0.5;
	return base + voxels * vec3(0.05, 0.075, 0.035) + stripe + blades;
}

// The Compatibility renderer takes albedo as it is shown on screen, without converting it.
vec3 to_albedo(vec3 colour) {
	return clamp(colour, vec3(0.0), vec3(1.0));
}
