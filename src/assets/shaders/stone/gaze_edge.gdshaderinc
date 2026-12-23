// Where his light falls. It goes out from him on the one side while its end comes in to him on the other.

// px its edge is wide, and how far it leans forward above and below him
const float SOFT = 46.0;
const float LEAN = 0.24;
// px it reaches to both sides of him on half the way
const float HALF_WAY = 120.0;

// px it reaches to the right and to the left of him, side goes from -1 to 1 while he turns
vec2 reach_of(float side) {
	return HALF_WAY * vec2(1.0 + side, 1.0 - side) / max(vec2(1.0 - side, 1.0 + side), 0.001);
}

float looked_at(vec2 away, float side) {
	vec2 lit = smoothstep(-SOFT, SOFT, reach_of(side) + vec2(-away.x, away.x) - abs(away.y) * LEAN + SOFT * 0.5);
	return lit.x * lit.y;
}
