shader_type canvas_item;
render_mode blend_disabled;

// The wave from inside its shadow: black water round the tower, further on the whole wall of it up to the crest.
// Something pale stands upright in it. Drawn in the texels of its plane.
uniform float clock = 0.0;
// from the depth of the water to its foam
uniform vec4 tones[10] : source_color;
uniform vec2 corner = vec2(-440.0, -1110.0);
// where the streaks of its face come from
uniform vec2 root = vec2(330.0, 900.0);
// e-folds a second
uniform float climb = 0.045;
uniform float crest = -930.0;
// its lip against the one over the town
uniform float bigger = 1.9;
// where the storm shines through it, middle and one over its reach
uniform vec4 shines[6];
uniform float strong[6];
// how light its skin lies in the storm, black where there is only water, and where the drawing lies
uniform sampler2D pale : hint_default_black, filter_linear, repeat_disable;
uniform vec4 pale_at = vec4(-170.0, -1010.0, 1180.0, 1300.0);
// its eye from shut to open, one below the other
uniform sampler2D eye : hint_default_black, filter_linear, repeat_disable;
uniform vec4 eye_at = vec4(300.0, -700.0, 160.0, 120.0);
uniform float looks = 8.0;
// seconds from one blink to the next
uniform float blink = 7.0;

// what it carries, drawn dark on clear, and where the drawing lies
uniform sampler2D drowned : hint_default_transparent, filter_nearest, repeat_disable;
uniform vec4 drowned_at = vec4(226.0, -252.0, 900.0, 230.0);
// the line from its brow to the one that swims before it: where it begins, how it bends, where that one is
uniform vec2 brow = vec2(410.0, -742.0);
uniform vec2 bend = vec2(720.0, -640.0);
uniform vec2 lure = vec2(560.0, -452.0);
// seconds he takes to wander round, twice as often up and down
uniform float round_trip = 12.8;

const float FOAM = 9.0;

varying vec2 texel;

void vertex() {
	texel = VERTEX + corner;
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

float crest_at(float x) {
	float peak = 1.0 - abs(noise(vec2(x * 0.013 - clock * 0.09, 4.0)) * 2.0 - 1.0);
	return crest + 0.00012 * (x - 640.0) * (x - 640.0) - 46.0 * peak * peak * peak + 20.0 * noise(vec2(x * 0.034 - clock * 0.22, 6.0)) + 7.0 * noise(vec2(x * 0.11 - clock * 0.6, 9.0));
}

// the lower end of what falls over from the crest
float lip_at(vec2 at) {
	float line = crest_at(at.x) + 74.0;
	float drop = (at.y - line) / bigger;
	float x = at.x / bigger + 0.30 * drop + 0.0035 * drop * abs(drop);
	float swell = noise(vec2(x * 0.017 - clock * 0.07, 2.0));
	float claw = 1.0 - abs(noise(vec2(x * 0.040 - clock * 0.12, 5.0)) * 2.0 - 1.0);
	float nail = 1.0 - abs(noise(vec2(x * 0.13 - clock * 0.25, 7.0)) * 2.0 - 1.0);
	return line + bigger * (-40.0 + 52.0 * swell + 34.0 * claw * claw * claw + 17.0 * nail * nail * nail + 6.0 * noise(vec2(x * 0.45, clock * 1.3)));
}

float shreds(vec2 at, float left) {
	if (abs(left) > 26.0 * bigger) {
		return 0.0;
	}
	float x = (at.x - 0.30 * left) / bigger;
	float y = at.y / bigger;
	return bigger * (30.0 * (noise(vec2(x * 0.11, y * 0.040 - clock * 1.6)) - 0.5) + 14.0 * (noise(vec2(x * 0.27, y * 0.085 - clock * 3.9)) - 0.5));
}

float falling(vec2 at, float under, float left) {
	under /= bigger;
	left /= bigger;
	float x = at.x / bigger + 0.30 * under;
	float veil = noise(vec2(x * 0.10, under * 0.012 - clock * 0.6)) * 0.45 + noise(vec2(x * 0.31, under * 0.022 - clock * 1.0)) * 0.35 + noise(vec2(x * 0.75, under * 0.05 - clock * 1.7)) * 0.20;
	float thin = exp(-pow((under - 13.0) / 20.0, 2.0));
	float light = 0.17 + 0.36 * veil * (0.45 + 0.55 * smoothstep(120.0, 0.0, under)) + 0.24 * thin;
	float torn = noise(vec2(at.x * 0.24, under * 0.16 - clock * 1.6));
	light += 0.36 * smoothstep(26.0, 0.0, left) * smoothstep(0.22, 0.62, veil * 0.6 + torn * 0.55);
	// foam breaks over its top here and there
	float froth = smoothstep(0.42, 0.78, noise(vec2(at.x * 0.045 - clock * 0.5, 13.0)) * 0.7 + noise(vec2(at.x * 0.31, under * 0.4 - clock * 1.4)) * 0.4);
	return max(light, froth * (0.78 - under / (2.0 + 9.0 * froth)));
}

// how its skin stands in the light at a place, it sways like weed
float skin_at(vec2 at) {
	at.x += 7.0 * sin(at.y * 0.0085 - clock * 0.42) * smoothstep(-560.0, -260.0, at.y);
	at.y += 3.0 * sin(at.x * 0.006 + clock * 0.35);
	vec2 in_eye = (at - eye_at.xy) / eye_at.zw;
	if (all(greaterThan(in_eye, vec2(0.0))) && all(lessThan(in_eye, vec2(1.0)))) {
		float lid = abs(fract(clock / blink) * 2.0 - 1.0);
		float open = (looks - 1.0) * smoothstep(0.04, 0.30, lid);
		float at_look = floor(open);
		float now = texture(eye, vec2(in_eye.x, (at_look + clamp(in_eye.y, 0.01, 0.99)) / looks)).r;
		float next = texture(eye, vec2(in_eye.x, (min(at_look + 1.0, looks - 1.0) + clamp(in_eye.y, 0.01, 0.99)) / looks)).r;
		return mix(now, next, open - at_look);
	}
	return texture(pale, (at - pale_at.xy) / pale_at.zw).r;
}

float line_at(vec2 at) {
	float turn = clock * TAU / round_trip;
	vec2 end = lure + vec2(26.0 * sin(turn), 13.0 * sin(2.0 * turn));
	float near = 1000.0;
	float along = 0.0;
	vec2 from = brow;
	for (int i = 1; i <= 14; i++) {
		float t = float(i) / 14.0;
		vec2 to = mix(mix(brow, bend, t), mix(bend, end, t), t);
		vec2 way = to - from;
		float part = clamp(dot(at - from, way) / dot(way, way), 0.0, 1.0);
		float off = distance(at, from + way * part);
		if (off < near) {
			near = off;
			along = t;
		}
		from = to;
	}
	return smoothstep(1.5, 0.5, near) * (0.35 + 0.65 * smoothstep(0.35, 1.0, along));
}

float climbing(vec2 at, float below) {
	vec2 from = at - root;
	float up = log(length(from));
	float way = atan(from.x, -from.y) + 0.22 * (up - 5.6);
	float run = clock * climb;
	float pull = noise(vec2(way * 26.0, up * 2.2 - run * 2.2)) * 0.5 + noise(vec2(way * 74.0, up * 4.0 - run * 4.0)) * 0.32 + noise(vec2(way * 190.0, up * 8.0 - run * 8.0)) * 0.18;
	float light = 0.10;
	for (int i = 0; i < 6; i++) {
		vec2 a = (at - shines[i].xy) * shines[i].zw;
		light += strong[i] * exp(-dot(a, a));
	}
	float skin = skin_at(at + vec2(7.0 * (pull - 0.5), 0.0));
	float there = smoothstep(0.03, 0.12, skin);
	light *= 0.40 + 1.2 * pull;
	vec2 in_town = (at - drowned_at.xy + vec2(9.0 * (pull - 0.5), 0.0)) / drowned_at.zw;
	light *= 1.0 - 0.8 * texture(drowned, in_town).a * smoothstep(0.96, 0.40, in_town.y);
	light = mix(light, 0.62 * skin * (0.45 + 1.1 * pull), 0.94 * there);
	if (at.x > 300.0 && at.y > -760.0 && at.y < -420.0) {
		light = mix(light, 0.42, 0.8 * line_at(at));
	}
	// foam drawn out to threads
	vec2 flow = vec2(way * 21.0, (up - run) * 2.6);
	flow.x += 1.2 * noise(vec2(way * 9.0, (up - run) * 6.0));
	float some = smoothstep(0.42, 0.75, noise(flow * vec2(0.33, 0.9) + 31.0));
	float thread = abs(noise(flow * vec2(2.6, 1.25)) - 0.5) + 0.7 * abs(noise(flow * vec2(6.1, 2.4) + 11.0) - 0.5);
	light += (0.05 + 0.30 * light) * some * smoothstep(0.12, 0.02, thread) * (1.0 - 0.5 * there);
	// the lip throws its shadow into the hollow
	return light * smoothstep(-8.0, 78.0 * bigger, below) + 0.012;
}

void fragment() {
	vec2 at = floor(texel) + 0.5;
	float under = at.y - crest_at(at.x);
	float light;
	if (under > 0.0) {
		float left = lip_at(at) - at.y;
		left += shreds(at, left);
		light = left > 0.0 ? falling(at, under, left) : climbing(at, -left);
	} else {
		float cloud = noise(vec2(at.x * 0.007 - clock * 0.02, at.y * 0.021)) * 0.5 + noise(vec2(at.x * 0.021 - clock * 0.05, at.y * 0.055)) * 0.3 + noise(vec2(at.x * 0.06, at.y * 0.16)) * 0.2;
		vec2 rift = (at - vec2(880.0, -1010.0)) / vec2(300.0, 70.0);
		light = (0.24 + 0.30 * exp(-dot(rift, rift))) * smoothstep(0.38, 0.72, cloud);
		// the storm tears its top off, to the right like the rain
		float from = at.x + under * 1.9;
		float gust = noise(vec2(from * 0.020 - clock * 0.45, 3.0 - under * 0.02));
		float drops = noise(vec2(from * 0.15 - clock * 2.1, under * 0.10 + clock * 0.8));
		light += 0.50 * exp(under / (8.0 + 62.0 * gust * gust)) * smoothstep(0.34, 0.70, drops * 0.6 + gust * 0.5);
	}
	COLOR = tones[clamp(int(floor(clamp(light, 0.0, 1.0) * FOAM + bayer(at))), 0, 9)];
}
