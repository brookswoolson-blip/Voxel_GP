// A plain gradient sky, from overhead down to the haze at the horizon.
shader_type sky;

const int STOPS = 6;

uniform vec3 stops[STOPS] : source_color;

void sky() {
	float share = clamp(1.0 - asin(clamp(EYEDIR.y, 0.0, 1.0)) / 0.5, 0.0, 1.0) * float(STOPS - 1);
	int below = min(int(share), STOPS - 2);
	COLOR = mix(stops[below], stops[below + 1], share - float(below));
}
