shader_type canvas_item;
render_mode blend_disabled;

// an explosion caught in the middle: petals of fire come out of its heart one after the other, as thin as glass, behind them billows of soot
uniform float clock = 0.0;
// eight petals side by side, red says how hot
uniform sampler2D petals : hint_default_transparent, filter_linear, repeat_disable;
// from soot to the thin edge
uniform vec4 ramp[9] : source_color;
uniform float radius = 235.0;
// how much longer the ones are that go up
uniform float rising = 0.34;
// seconds a petal lives
uniform float period = 13.0;
uniform float exposure = 1.35;
uniform float seed = 3.0;
// its smoke ends in billows and the sky goes on behind it
uniform bool open = false;

const int COUNT = 30;
const float KINDS = 8.0;
const float STEPS = 12.0;

varying vec2 texel;

void vertex() {
	texel = VERTEX;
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

// closes round the heart after `round` cells
float noise(vec2 p, float round_) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, round_);
	float b = mod(i.x + 1.0, round_);
	return mix(mix(hash(vec2(a, i.y)), hash(vec2(b, i.y)), f.x), mix(hash(vec2(a, i.y + 1.0)), hash(vec2(b, i.y + 1.0)), f.x), f.y);
}

// how far to the side of the heart a place lies, 0 above it
float to_side(vec2 at) {
	return abs(at.x) / (length(at) + 1.0) - 0.3;
}

void fragment() {
	vec2 at = floor(texel) + 0.5;
	float r = length(at * vec2(1.0, 1.05)) + 0.001;
	float way = atan(at.x, -at.y) / TAU;
	float out_ = log(r / 20.0 + 1.0);
	float roll = abs(noise(vec2(way * 16.0 + 8.0, out_ * 5.2 - clock * 0.16 + seed), 16.0) * 2.0 - 1.0);
	float roll_small = abs(noise(vec2(way * 32.0 + 3.0, out_ * 10.0 - clock * 0.26 + seed), 32.0) * 2.0 - 1.0);
	float heat = (0.62 * exp(-r / (radius * 0.42)) + 0.16 * exp(-r / (radius * 1.25))) * (0.55 + 0.75 * (roll * 0.65 + roll_small * 0.35));
	float born = clock * float(COUNT) / period + 400.0;
	float hot = 0.42 + 1.05 * exp(-r / (radius * 0.55));
	bool covered = false;
	// the oldest lie at the back
	for (int j = COUNT - 1; j >= 0; j--) {
		float age = (float(j) + fract(born)) / float(COUNT);
		float id = mod(floor(born) - float(j), 4096.0) + seed;
		float luck = hash(vec2(id, 7.0));
		float kind = hash(vec2(id, 31.0));
		float turn = id * 2.39996 + (luck - 0.5) * 0.5 * age;
		vec2 to = vec2(sin(turn), -cos(turn));
		float size = radius * (0.20 + pow(age, 0.7)) * (0.72 + 0.5 * luck) * (1.0 - rising * to.y * (0.4 + 0.6 * age));
		vec2 q = at + vec2(0.0, rising * radius * 0.35 * age * age);
		float along = dot(q, to) / size + 0.06;
		if (along <= 0.0 || along >= 1.0) {
			continue;
		}
		float across = dot(q, vec2(-to.y, to.x)) + (kind - 0.5) * 0.9 * size * along * along * age;
		across /= size * 0.5714 * (1.30 - 0.30 * age);
		if (abs(across) >= 0.49) {
			continue;
		}
		float petal = texture(petals, vec2((across + 0.5 + floor(kind * KINDS)) / KINDS, 1.0 - along)).r;
		if (petal > 0.02) {
			float fresh = min(age / 0.12, 1.0) * min((1.0 - age) / 0.45, 1.0);
			heat = heat * (1.0 - 0.42 * min(fresh * 2.0, 1.0)) + petal * hot * fresh;
			covered = covered || petal * hot * fresh > 0.06;
		}
	}
	float level = clamp(floor((1.0 - exp(-heat * exposure)) * STEPS + 0.5 + 0.7 * (bayer(at) - 0.5)), 0.0, STEPS) / STEPS;
	if (open && !covered && r * (1.0 + 0.45 * max(to_side(at), 0.0)) > radius * (0.72 + 0.42 * roll + 0.16 * roll_small)) {
		discard;
	}
	float x = level * 8.0;
	int i = min(int(x), 7);
	COLOR = vec4(mix(ramp[i].rgb, ramp[i + 1].rgb, x - float(i)), 1.0);
}
