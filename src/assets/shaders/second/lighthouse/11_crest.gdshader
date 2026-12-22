shader_type canvas_item;
render_mode skip_vertex_transform, unshaded;
// the wave that hung over the town all the time. The lamp shows how near it is, and it comes down ahead of the teeth in it

uniform float clock = 0.0;
uniform float open = 1.0;
uniform vec2 meet;
uniform vec2 lamp;
uniform float heading;
uniform float power = 0.0;
uniform float bare = 0.0;
// 32 cells of noise on each side
uniform sampler2D cells : filter_linear, repeat_enable;
// from the depth to the thin edge
uniform vec4 tones[8] : source_color;
uniform vec4 crest : source_color = vec4(0.88, 1.0, 0.95, 1.0);
// px over the middle of the view, how far past him it has fallen in the end, and how much sooner than the jaw
uniform float rest = 205.0;
uniform float past = 60.0;
uniform float early = 2.6;

const vec2 SIZE = vec2(1080.0, 660.0);
const float TONGUES = 96.0;

varying vec2 world;
varying float high;
varying flat vec2 beam_way;

void vertex() {
	float still = pow(open, early);
	vec2 middle = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	high = mix(SIZE.y, -TONGUES, UV.y);
	beam_way = vec2(cos(heading), sin(heading));
	world = vec2(middle.x, mix(meet.y, middle.y, still)) + vec2((UV.x - 0.5) * SIZE.x, -high - mix(-past, rest, still));
	VERTEX = world;
}

float bayer(vec2 at) {
	vec2 near = floor(mod(at, 4.0));
	vec2 wide = floor(near * 0.5);
	return fract(wide.x * 0.5 + wide.y * wide.y * 0.75) * 0.25 + fract(near.x * 0.5 + near.y * near.y * 0.75) + 0.03125;
}

float noise(vec2 p) {
	return textureLod(cells, p / 32.0, 0.0).r;
}

void fragment() {
	vec2 at = floor(world) + 0.5;
	float claw = 1.0 - abs(noise(vec2(at.x * 0.021 + clock * 0.4, 3.0)) * 2.0 - 1.0);
	float tongue = 58.0 * claw * claw * claw + 24.0 * noise(vec2(at.x * 0.055 - clock * 0.8, 8.0)) + 9.0 * noise(vec2(at.x * 0.23, clock * 5.0));
	float inside = floor(high + tongue);
	if (inside < 0.0) {
		discard;
	}
	float veil = noise(vec2(at.x * 0.045 + 0.4 * noise(at * 0.02), at.y * 0.010 - clock * 0.9)) * 0.55 + noise(vec2(at.x * 0.14, at.y * 0.021 - clock * 1.7)) * 0.30;
	float light = exp(-inside / 44.0);
	float tone = 0.05 + 0.30 * veil;
	if (inside < 170.0) {
		veil += noise(vec2(at.x * 0.43, at.y * 0.045 - clock * 3.0)) * 0.15;
		float thread = abs(noise(vec2(at.x * 0.075 + inside * 0.012, at.y * 0.016 - clock * 1.2)) - 0.5);
		tone = 0.05 + 0.30 * veil + light * (0.10 + 0.58 * veil) + (0.03 + 0.24 * light) * smoothstep(0.035, 0.0, thread);
	} else {
		tone += 0.02;
	}
	int step_ = clamp(int(floor(tone * 8.0 + bayer(at) - 0.5)), 0, 7);
	vec3 water = inside < 2.0 ? crest.rgb * 0.80 : (inside < 4.0 ? mix(tones[7], crest, 0.2).rgb : tones[step_].rgb);
	// the lamp shines into it from below
	vec2 ray = world - lamp;
	float off = length(ray);
	float slope = (ray.y * beam_way.x - ray.x * beam_way.y) / max(dot(ray, beam_way), 0.001);
	float beam = dot(ray, beam_way) > 0.0 ? smoothstep(0.16, 0.05, abs(slope)) * exp(-off / 500.0) : 0.0;
	float warm = floor(power * (0.9 * beam + 0.95 * exp(-off / 105.0)) * 6.0 + bayer(at)) / 6.0;
	water += vec3(0.74, 0.60, 0.33) * warm * (0.14 + veil * 0.8);
	COLOR = vec4(water, 0.97 * max(bare, power));
}
