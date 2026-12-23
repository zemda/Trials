const float SOFT = 46.0;
const float LEAN = 0.24;
const float HALF_WAY = 120.0;

vec2 reach_of(float side) {
	return HALF_WAY * vec2(1.0 + side, 1.0 - side) / max(vec2(1.0 - side, 1.0 + side), 0.001);
}

float looked_at(vec2 away, float side) {
	vec2 lit = smoothstep(-SOFT, SOFT, reach_of(side) + vec2(-away.x, away.x) - abs(away.y) * LEAN + SOFT * 0.5);
	return lit.x * lit.y;
}
