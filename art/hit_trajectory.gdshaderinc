const float GRAVITY = 9.81;

// Derselbe Schnitt für den Tropfen im Flug und seine Spur am Boden.
bool behind_wall(float data, vec2 offset, vec2 forward) {
	float wall = (data - round(data)) * 16.0;
	if (wall > 0.0) {
		return offset.x * sign(forward.x) >= wall;
	}
	return wall < 0.0 && offset.y * sign(forward.y) >= -wall;
}

// Flug und Bodenspur liegen in getrennten Puffern mit unterschiedlichen Instanznummern.
vec3 hit_velocity(vec3 flow, vec2 origin, float start, float height, float power) {
	float seed = fract(dot(origin, vec2(0.618, 0.417)) + start * 17.31);
	flow.x *= seed < 0.5 ? -1.0 : 1.0;
	flow.x += (seed - 0.5) * 0.8;
	return flow * power * clamp(sqrt(height / 1.25), 0.76, 1.18);
}

float landing_time(float vertical, float height) {
	return (vertical + sqrt(vertical * vertical + 2.0 * GRAVITY * height)) / GRAVITY;
}
