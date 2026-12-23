// x and y of him, z the row his eye is in
uniform vec3 him = vec3(0.0);
// px around him that stay open, and where the hole ends
const vec2 HOLE = vec2(84.0, 168.0);

// of what stands between him and the eye, 0 where he is
float shut_at(vec2 at, float torn) {
	return smoothstep(HOLE.x, HOLE.y, length((at - him.xy) * vec2(1.0, 1.2)) + torn * 26.0);
}
