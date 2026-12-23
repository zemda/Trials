uniform vec3 him = vec3(0.0);
const vec2 HOLE = vec2(84.0, 168.0);

float shut_at(vec2 at, float torn) {
	return smoothstep(HOLE.x, HOLE.y, length((at - him.xy) * vec2(1.0, 1.2)) + torn * 26.0);
}
