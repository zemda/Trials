shader_type canvas_item;
// sea that shoots in through a window. It flies to the right end of the rectangle, the first `slug` px of it strike, behind them it tears into threads

uniform float clock = 0.0;
uniform float slug = 96.0;
// px it flies in a second, only the look of the water in it
uniform float speed = 420.0;
// how much wider its head is, and how far drops fly ahead of it
uniform float crown = 0.0;
// the outer faces of the walls it comes out of, px in the level
uniform vec2 walls = vec2(-1e6, 1e6);
uniform vec4 tones[8] : source_color;
uniform vec4 crest : source_color = vec4(0.88, 1.0, 0.95, 1.0);

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float bayer(vec2 at) {
	ivec2 c = ivec2(mod(at, 4.0));
	const float order[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
	return (order[c.y * 4 + c.x] + 0.5) / 16.0;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	if (world.x < walls.x || world.x > walls.y) {
		discard;
	}
	vec2 size = 1.0 / fwidth(UV) * vec2(fwidth(world.x) + fwidth(world.y)) * 0.5;
	vec2 at = floor(world) + 0.5;
	// px behind its tip and px from its middle
	float behind = floor((1.0 - UV.x) * size.x);
	float across = floor((UV.y - 0.5) * size.y) + 0.5;
	float half_ = size.y * 0.5;
	float flow = behind + clock * speed;
	float torn = clamp((behind - slug) / 60.0, 0.0, 1.0);
	// a blunt head, wider when it has a crown, then a neck
	float head = 1.0 - pow(clamp(1.0 - behind / (half_ * 1.1), 0.0, 1.0), 2.4);
	float wide = half_ * mix(0.80, 1.0, crown * smoothstep(70.0, 14.0, behind)) * head;
	wide -= (2.0 + 5.0 * torn) * noise(vec2(flow * 0.055, 4.0 + sign(across))) + 2.0 * noise(vec2(flow * 0.21, 9.0 + sign(across)));
	float inside = wide - abs(across);
	float drop = step(0.90, hash(floor(vec2(flow * 0.25, across * 0.5)))) * step(-7.0, inside) * step(inside, 0.0) * step(3.0, behind) * step(behind, slug);
	if (inside < 0.0 && drop < 0.5) {
		discard;
	}
	float thread = noise(vec2(flow * 0.016, across * 0.34 + 3.0)) * 0.6 + noise(vec2(flow * 0.045, across * 0.8 - 7.0)) * 0.4;
	if (torn > 0.0 && thread < 0.30 + 0.24 * torn) {
		discard;
	}
	float rim = exp(-max(inside, 0.0) / 3.2);
	float nose = exp(-behind / 22.0);
	float tone = 0.20 + 0.42 * thread + 0.26 * rim + 0.42 * nose * (0.5 + 0.5 * thread);
	float glint = smoothstep(0.045, 0.0, abs(noise(vec2(flow * 0.012, across * 0.21 + 21.0)) - 0.52));
	tone += 0.34 * glint;
	tone *= mix(1.0, 0.44, smoothstep(0.0, 0.35, torn));
	int step_ = clamp(int(floor(tone * 8.0 + bayer(at) - 0.5)), 0, 7);
	bool edge = torn == 0.0 && (inside < 1.6 || drop > 0.5);
	COLOR = edge ? crest : tones[step_];
	COLOR.a = edge ? 1.0 : (torn > 0.0 ? 0.86 : 0.94);
}
