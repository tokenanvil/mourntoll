shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://art/cover.gdshaderinc"

uniform int depth;
varying float height;

void vertex() {
	height = VERTEX.y;
}

void fragment() {
	if (faded_pixel(FRAGCOORD.xy)) {
		discard;
	}
	float rim = pow(1.0 - abs(dot(VIEW, NORMAL)), 2.0);
	float time = sqrt(max(1.5 - height, 0.0)) * 37.0 - TIME * 12.0;
	float glint = pow(0.5 + 0.5 * sin(time), 6.0);
	vec3 tint = depth == 0 ? vec3(0.09, 0.42, 0.38) : vec3(0.21, 0.61, 0.86);
	if (depth == 2) {
		tint = vec3(1.0, 0.21, 0.026);
	}
	ALBEDO = tint * (0.43 + rim * 0.77 + glint * 0.44) + glint * 0.1;
}
