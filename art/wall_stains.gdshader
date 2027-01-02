shader_type spatial;

uniform float elapsed;
uniform float dry_seconds;
uniform float light_gain = 1.0;
varying flat vec3 spray;

void vertex() {
	spray = vec3(elapsed - INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.yz);
}

void fragment() {
	float age = spray.x;
	vec2 p = UV - vec2(0.5, 0.31);
	p.x += min(p.y, 0.08) * spray.z * 0.56;
	float theta = atan(p.y, p.x) + spray.y;
	float grit = sin(11.0 * theta) * sin(7.0 * theta) + 0.47 * cos(37.0 * theta);
	float blot = length(p * vec2(0.83, 1.2)) - (0.17 + 0.077 * grit) * smoothstep(0.0, 0.07, age);
	float line = p.x * 17.0 + spray.y * 1.42;
	float weight = 0.5 + 0.5 * sin(floor(line) * 47.31);
	float run = (0.15 + 0.49 * weight) * smoothstep(0.04, 1.72, age);
	bool drip = abs(p.x) < 0.14 && p.y > 0.0 && p.y < run && abs(fract(line) - 0.5) < 0.06 + weight * 0.12;
	vec2 cell = p * 26.0;
	float dot_size = fract(sin(dot(floor(cell), vec2(17.1, 41.3)) + spray.y) * 615.41);
	bool drop = length(p) < 0.45 && length(fract(cell) - 0.5) < (dot_size - 0.88) * 2.4;
	if (age < 0.0 || (blot > 0.0 && !drip && !drop)) {
		discard;
	}
	float dry = smoothstep(0.0, dry_seconds, age);
	ALBEDO = mix(vec3(0.32, 0.003, 0.007), vec3(0.056, 0.009, 0.004), dry);
	EMISSION = ALBEDO * 0.25 * light_gain;
	ROUGHNESS = mix(0.32, 0.93, dry);
}
