uniform vec4 landing;
uniform float landing_height;
uniform float gradient;
uniform vec4 crossing;
uniform float crossing_height;

float step_run(vec2 point, vec4 top) {
	vec2 offset = abs(point - top.xy) - top.zw;
	return max(0.0, max(offset.x, offset.y));
}

// Die Markierung berührt die Vorderkanten der Stufen. Entlang der
// Ecken bestimmt die jeweils weiter entfernte Podestkante die Höhe.
float floor_offset(vec3 world) {
	if (landing_height <= 0.0 && crossing_height <= 0.0) {
		return 0.0;
	}
	float gate = landing_height - step_run(world.xz, landing) * gradient;
	float passage = crossing_height - step_run(world.xz, crossing) * gradient;
	return max(0.0, max(gate, passage)) + 0.035 - world.y;
}
