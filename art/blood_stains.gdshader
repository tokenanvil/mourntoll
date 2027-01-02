shader_type spatial;
#include "res://art/hit_trajectory.gdshaderinc"
#include "res://art/stairs.gdshaderinc"

uniform float elapsed;
uniform float dry_seconds;
uniform float light_gain = 1.0;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 stairs;
uniform vec3 step_shape;
uniform bool terrace;
uniform vec4 bridge;
uniform bool hide_deck;
varying flat float dryness;
varying vec2 world;
varying vec2 local;

// Das Podest steigt von allen Seiten an, die Kryptatreppe nur von vorn.
float floor_height(vec2 point) {
	if (crossing_height > 0.0) {
		float steps = ceil(step_run(point, crossing) / step_shape.x);
		float height = crossing_height - steps * step_shape.y;
		if (height > 0.0) {
			return height;
		}
	}
	vec2 inside = stairs.zw - abs(point - stairs.xy);
	if (step_shape.z == 0.0 || min(inside.x, inside.y) < 0.0) {
		return 0.0;
	}
	float depth = terrace ? min(inside.x, inside.y) : stairs.y + stairs.w - point.y;
	return min(step_shape.z, 1.0 + floor(depth / step_shape.x)) * step_shape.y;
}

void vertex() {
	float age = elapsed - INSTANCE_CUSTOM.x;
	float height = INSTANCE_CUSTOM.y;
	float power = INSTANCE_CUSTOM.z;
	float radius = UV2.y * power;
	vec2 center = vec2(0.0);
	local = VERTEX.xz;
	if (radius > 0.0) {
		vec3 v = hit_velocity(vec3(UV.x, UV2.x, UV.y), MODEL_MATRIX[3].xz, INSTANCE_CUSTOM.x, height, power);
		float flight = landing_time(v.y, height);
		age -= flight;
		float spread = smoothstep(0.0, 0.055, age);
		vec2 axis = normalize(v.xz);
		VERTEX.x *= 1.0 + length(v.xz) * 0.24 * spread;
		center = v.xz * (flight + 0.018 * spread);
		if (behind_wall(INSTANCE_CUSTOM.w, (mat3(MODEL_MATRIX) * vec3(center.x, 0.0, center.y)).xz, MODEL_MATRIX[2].xz)) {
			radius = 0.0;
		}
		VERTEX.xz = center + mat2(axis, vec2(-axis.y, axis.x)) * VERTEX.xz
			* radius * (1.0 + 1.6 * spread) * step(0.0, age);
	} else {
		// Nur beim tödlichen Treffer läuft zusätzlich Blut direkt unter der Figur zusammen.
		radius = 0.035;
		VERTEX.xz *= vec2(0.46, 0.34) * round(INSTANCE_CUSTOM.w) * smoothstep(0.0, 0.65, age);
	}
	float density = clamp(radius * 29.0 + 0.24 * (COLOR.r - 0.5), 0.0, 1.0);
	dryness = smoothstep(0.0, dry_seconds * mix(0.4, 1.0, density), age);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	// Alle vier Ecken eines Tropfens gehören zur selben Stufe.
	vec2 contact = (MODEL_MATRIX * vec4(center.x, 0.0, center.y, 1.0)).xz;
	float floor_y = floor_height(contact);
	if (bridge.w > 0.0 && MODEL_MATRIX[3].y > 0.0 && abs(contact.y - bridge.x) <= bridge.y) {
		float ramp = 6.0;
		floor_y = bridge.w * clamp((bridge.z - abs(world.x)) / ramp, 0.0, 1.0);
		if (hide_deck && abs(contact.x) <= bridge.z - ramp) {
			VERTEX.xz = vec2(0.0);
		}
	}
	VERTEX.y = floor_y - MODEL_MATRIX[3].y + 0.018 + 0.006 * COLOR.g - 0.008 * dryness;
	vec3 fresh = mix(vec3(0.32, 0.004, 0.008), vec3(0.105, 0.001, 0.003), density);
	COLOR.rgb = mix(fresh, vec3(0.046, 0.008, 0.004) * (1.2 - 0.45 * density), dryness);
}

void fragment() {
	float grit = texture(grain, world * 0.82).r;
	float rim = dot(local, local) + (grit - 0.5) * 0.85;
	if (rim > 0.75) {
		discard;
	}
	ALBEDO = COLOR.rgb * (0.62 + 0.8 * grit + 0.18 * rim);
	SPECULAR = mix(0.23, 0.06, dryness);
	ROUGHNESS = mix(0.39 + 0.32 * grit, 0.96, dryness);
	EMISSION = ALBEDO * mix(0.28, 0.10, dryness) * light_gain;
}
