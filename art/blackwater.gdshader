shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://art/cover.gdshaderinc"

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform int depth;
uniform bool dark;
uniform bool streams;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float radius = length(p);
	if (radius > 1.0 || faded_pixel(FRAGCOORD.xy)) {
		discard;
	}
	// Ein Tropfen fällt von der Kette. Die Ringe laufen unter dem Steinrand aus.
	float phase = fract(TIME * 0.32 + float(depth) * 0.23);
	float crest = length(p + vec2(0.24, 0.24)) - phase * 1.85;
	float wake = (1.0 - smoothstep(0.0, 0.39, abs(crest))) * (1.0 - phase);
	float rings = cos(crest * 51.0) * wake;
	vec2 ripple = vec2(0.027, -0.055) * TIME;
	float glint = texture(grain, p * vec2(0.42, 1.6) + ripple).r;
	float eddy = texture(grain, p.yx * 0.63 - ripple * 0.68).r;
	vec2 q = p + vec2(glint - 0.5, eddy - 0.5) * 0.27 + rings * 0.038;
	// Licht der beiden Kerzengruppen, des Seilrads oder der heißen Form.
	float band = abs(q.x + q.y);
	float mirror = abs(band - (depth == 2 ? 0.0 : 0.88));
	float shine = (1.0 - smoothstep(0.0, 0.39, mirror)) * smoothstep(0.39, 0.75, glint);
	float net = 1.0 - smoothstep(0.0, 0.074, abs(eddy - glint + rings * 0.086));
	float rim = 1.0 - smoothstep(0.75, 0.92, radius);
	vec3 tint = depth == 1 ? vec3(0.12, 0.67, 0.86) : vec3(0.032, 0.34, 0.32);
	vec3 reflected = vec3(0.93, 0.55, 0.15);
	if (depth == 1) {
		reflected = vec3(0.77, 1.0, 0.96);
	} else if (depth == 2) {
		tint = vec3(0.22, 0.21, 0.29);
		reflected = vec3(1.0, 0.21, 0.025);
	}
	if (dark) {
		reflected = vec3(0.0);
		tint = vec3(0.029, 0.038, 0.046);
	}
	float foam = smoothstep(0.78, 0.87, length(q)) * (0.12 + 0.48 * glint);
	ALBEDO = vec3(0.003, 0.009, 0.017) + rim * (reflected * shine * 0.86
		+ tint * (0.072 + foam + 0.23 * net * glint + 0.69 * max(0.0, rings)));
	if (streams) {
		// In einen Achtelsektor falten. Der nächste Strahl trifft bei r = 0,87.
		vec2 sector = abs(p);
		vec2 axis = vec2(max(sector.x, sector.y), min(sector.x, sector.y));
		float jet = min(length(axis - vec2(0.87, 0.0)), length(sector - vec2(0.615)));
		float froth = (1.0 - smoothstep(0.01, 0.095, jet)) * (0.4 + glint);
		float wave = sin(jet * 88.0 - TIME * 9.0 + eddy * 2.4);
		float wakelet = (1.0 - smoothstep(0.04, 0.32, jet)) * max(wave, 0.0);
		ALBEDO += (tint + 0.36 * reflected) * (froth + wakelet * 0.4);
	}
}
