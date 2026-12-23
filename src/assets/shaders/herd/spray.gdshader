shader_type canvas_item;

// water the gale tears off the waves, thin and fast, all of its motion is made here

// px the streaks repeat after, more than the view
uniform vec2 field = vec2(1000.0, 560.0);
// px a second
uniform vec2 wind = vec2(-820.0, 96.0);
// px a streak is long and wide at most
uniform vec2 shape = vec2(62.0, 1.2);
// seconds between two gusts
uniform float breath = 5.0;
// how far the view has moved on the plane of the streaks
instance uniform vec2 travel;
// where no streak shows, from the middle of the view, and the px it is wide to each side
instance uniform vec3 clear;

float random(float seed) {
	return fract(sin(seed * 12.9898) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	vec4 r = vec4(random(id), random(id + 31.7), random(id + 63.1), random(id + 97.3));
	float pace = 0.7 + 0.6 * r.w;
	vec2 at = mod(r.xy * field + wind * pace * TIME - travel, field) - 0.5 * field;
	vec2 along = normalize(wind);
	vec2 bit = VERTEX * shape * vec2(0.35 + 0.65 * r.z, 0.5 + 0.5 * r.y);
	VERTEX = at + along * bit.x + vec2(-along.y, along.x) * bit.y;
	float gust = 0.5 + 0.5 * sin(TIME * TAU / breath + at.x * 0.0036 + r.z);
	COLOR.a *= (0.3 + 0.7 * r.y) * (0.25 + 0.75 * gust * gust);
	// most of it is down where the waves are
	COLOR.a *= mix(0.4, 1.0, smoothstep(-120.0, 150.0, at.y));
	COLOR.a *= clear.z > 0.0 ? smoothstep(0.6, 1.6, distance(at, clear.xy) / clear.z) : 1.0;
}

void fragment() {
	float end = abs(UV.x * 2.0 - 1.0);
	COLOR.a *= 1.0 - end * end;
}
