shader_type canvas_item;

uniform int pictures = 4;
uniform vec2 field = vec2(1100.0, 760.0);
uniform vec2 wind = vec2(30.0, 14.0);
uniform float flutter = 26.0;
uniform vec2 size_range = vec2(1.0, 2.6);
instance uniform vec2 travel;
instance uniform vec3 clear;

float random(float seed) {
	return fract(sin(seed * 12.9898) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	vec4 r = vec4(random(id), random(id + 31.7), random(id + 63.1), random(id + 97.3));
	float pace = 0.6 + 0.8 * r.w;
	vec2 at = r.xy * field + wind * pace * TIME - travel;
	at.x += flutter * sin(TIME * (0.7 + r.z) + r.y * TAU);
	at = mod(at, field) - 0.5 * field;
	float turn = TIME * (0.4 + r.w) * (r.x < 0.5 ? 1.0 : -1.0) + r.z * TAU;
	vec2 shape = vec2(1.0, 0.35 + 0.65 * abs(sin(TIME * (0.9 + r.y) + r.x * TAU))) * mix(size_range.x, size_range.y, r.z * r.z);
	VERTEX = at + mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (VERTEX * shape);
	UV.x = (UV.x + floor(r.y * float(pictures))) / float(pictures);
	COLOR.a *= clear.z > 0.0 ? smoothstep(1.0, 2.0, distance(at, clear.xy) / clear.z) : 1.0;
}
