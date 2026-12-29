// Colours in the game are written as they are shown on screen.

// A colour as the renderer wants it. The Compatibility renderer works with colours as shown; the
// others work with linear light and convert the finished picture themselves.
vec3 to_albedo(vec3 colour) {
	vec3 shown = clamp(colour, vec3(0.0), vec3(1.0));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return shown;
#else
	return mix(pow((shown + 0.055) / 1.055, vec3(2.4)), shown / 12.92, lessThan(shown, vec3(0.04045)));
#endif
}
