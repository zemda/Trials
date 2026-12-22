shader_type canvas_item;
render_mode blend_disabled;

// The wall of water of the town going on to the right, where it comes nearer: its lip hangs lower, everything on it grows,
// its crest leaves the picture. At `goes_on` it is the same as wall_of_water.gdshader.
uniform float clock = 0.0;
uniform vec4 tones[10] : source_color;
uniform vec2 corner = vec2(1060.0, -316.0);
uniform float goes_on = 1060.0;
uniform vec2 root = vec2(560.0, 620.0);
uniform float climb = 0.05;
// from where to where it comes nearer, how much bigger it gets, how far its lip comes down and its crest goes up
uniform vec2 nearer = vec2(1950.0, 2750.0);
uniform float bigger = 1.8;
uniform float lower = 84.0;
uniform float higher = 170.0;
// where the storm shines through it, middle and one over its reach
uniform vec4 shines[5];
uniform float strong[5];
// its foot breaks over the roofs: from where to where that begins, how high it throws
uniform vec2 breaks = vec2(1430.0, 1760.0);
uniform float throws = 118.0;
uniform sampler2D town : hint_default_transparent, filter_nearest, repeat_disable;
uniform vec4 town_at = vec4(1150.0, -20.0, 760.0, 220.0);
uniform sampler2D fleet : hint_default_transparent, filter_linear, repeat_disable;
uniform vec4 fleet_at = vec4(2080.0, -150.0, 960.0, 420.0);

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

float near_at(float x) {
	return smoothstep(nearer.x, nearer.y, x);
}

// px along the wave, fewer of them where it is bigger
float along_at(float x) {
	float far = nearer.y - nearer.x;
	float t = clamp((x - nearer.x) / far, 0.0, 1.0);
	return x - (1.0 - 1.0 / bigger) * (far * (t * t * t - 0.5 * t * t * t * t) + max(x - nearer.y, 0.0));
}

float crest_at(float x) {
	float s = along_at(x);
	return -144.0 - higher * near_at(x) + 10.0 * noise(vec2(s * 0.021 - clock * 0.10, 4.0)) + 3.0 * noise(vec2(s * 0.09 - clock * 0.5, 9.0));
}

float lip_at(vec2 at, float size) {
	float line = -56.0 + lower * near_at(at.x);
	float drop = (at.y - line) / size;
	float x = along_at(at.x) + 0.30 * drop + 0.0035 * drop * abs(drop);
	float swell = noise(vec2(x * 0.017 - clock * 0.07, 2.0));
	float claw = 1.0 - abs(noise(vec2(x * 0.040 - clock * 0.12, 5.0)) * 2.0 - 1.0);
	float nail = 1.0 - abs(noise(vec2(x * 0.13 - clock * 0.25, 7.0)) * 2.0 - 1.0);
	return line + size * (-40.0 + 52.0 * swell + 34.0 * claw * claw * claw + 17.0 * nail * nail * nail + 6.0 * noise(vec2(x * 0.45, clock * 1.3)));
}

float shreds(vec2 at, float left, float size) {
	if (abs(left) > 26.0 * size) {
		return 0.0;
	}
	float x = along_at(at.x) - 0.30 * left / size;
	return size * (30.0 * (noise(vec2(x * 0.11, at.y * 0.040 / size - clock * 2.6)) - 0.5) + 14.0 * (noise(vec2(x * 0.27, at.y * 0.085 / size - clock * 6.2)) - 0.5));
}

float falling(vec2 at, float under, float left, float size) {
	float x = along_at(at.x) + 0.30 * under / size;
	under /= size;
	left /= size;
	float veil = noise(vec2(x * 0.10, under * 0.012 - clock * 0.9)) * 0.45 + noise(vec2(x * 0.31, under * 0.022 - clock * 1.5)) * 0.35 + noise(vec2(x * 0.75, under * 0.05 - clock * 2.6)) * 0.20;
	float thin = exp(-pow((under - 13.0) / 20.0, 2.0));
	float light = 0.26 + 0.42 * veil * (0.45 + 0.55 * smoothstep(120.0, 0.0, under)) + 0.34 * thin;
	float torn = noise(vec2(along_at(at.x) * 0.24, under * 0.16 - clock * 2.4));
	light += 0.55 * smoothstep(26.0, 0.0, left) * smoothstep(0.22, 0.62, veil * 0.6 + torn * 0.55);
	return max(light, 1.0 - under / 3.0);
}

float climbing(vec2 at, float below, float size) {
	// the streaks lean the way they do where it goes on, then stand up and lean again
	float lean = root.x < goes_on ? goes_on - root.x : 0.0;
	float side = lean * (0.35 + 0.65 * cos((at.x - goes_on) * 0.002856));
	vec2 from = vec2(side, at.y - root.y);
	float up = log(length(from));
	float way = atan(from.x, -from.y) + 0.22 * (up - 5.6) + 0.00105 * (along_at(at.x) - goes_on + lean - side);
	float run = clock * climb;
	float pull = noise(vec2(way * 26.0, up * 2.2 - run * 2.2)) * 0.5 + noise(vec2(way * 74.0, up * 4.0 - run * 4.0)) * 0.32 + noise(vec2(way * 190.0, up * 8.0 - run * 8.0)) * 0.18;
	float light = 0.22;
	for (int i = 0; i < 5; i++) {
		vec2 a = (at - shines[i].xy) * shines[i].zw;
		light += strong[i] * exp(-dot(a, a));
	}
	light *= 0.42 + 1.16 * pull;
	vec2 bent = at + vec2(9.0 * (pull - 0.5), 0.0);
	// below their feet they are lost in the dark water
	vec2 in_town = (bent - town_at.xy) / town_at.zw;
	vec2 in_fleet = (bent - fleet_at.xy) / fleet_at.zw;
	light *= 1.0 - 0.82 * texture(town, in_town).a * smoothstep(1.35, 0.85, in_town.y);
	light *= 1.0 - 0.86 * texture(fleet, in_fleet).a * smoothstep(1.2, 0.85, in_fleet.y);
	vec2 flow = vec2(way * 21.0, (up - run) * 2.6);
	flow.x += 1.2 * noise(vec2(way * 9.0, (up - run) * 6.0));
	float some = smoothstep(0.42, 0.75, noise(flow * vec2(0.33, 0.9) + 31.0));
	float thread = abs(noise(flow * vec2(2.6, 1.25)) - 0.5) + 0.7 * abs(noise(flow * vec2(6.1, 2.4) + 11.0) - 0.5);
	light += (0.08 + 0.40 * light) * some * smoothstep(0.12, 0.02, thread);
	return light * smoothstep(-8.0, 78.0 * size, below) + 0.015;
}

// how high the town stands before it, where he climbs it climbs too
float roofs_at(float x) {
	return 104.0 - 72.0 * smoothstep(1500.0, 2450.0, x) + 76.0 * smoothstep(2500.0, 2660.0, x);
}

float foot(vec2 at, float light) {
	float up = roofs_at(at.x) - at.y;
	if (up > throws * 1.5 || at.x < breaks.x) {
		return light;
	}
	float x = along_at(at.x) - 0.32 * up;
	float jet = noise(vec2(x * 0.021, clock * 0.30)) * 0.7 + noise(vec2(x * 0.071, clock * 0.62 + 5.0)) * 0.3;
	float high = throws * jet * jet * (1.2 + 0.6 * smoothstep(0.5, 0.9, jet)) * smoothstep(breaks.x, breaks.y, at.x);
	float drops = noise(vec2(x * 0.11, up * 0.034 - clock * 1.5)) * 0.5 + noise(vec2(x * 0.29, up * 0.075 - clock * 2.9)) * 0.32 + noise(vec2(at.x * 0.6, at.y * 0.5 + clock * 4.0)) * 0.18;
	float body = (high - up) / 30.0 + 2.6 * (drops - 0.5);
	float begins = breaks.x + 150.0 * noise(vec2(up * 0.022, 3.0)) + 50.0 * noise(vec2(up * 0.09, 8.0));
	return mix(light, 0.16 + 0.62 * drops * drops + 0.20 * smoothstep(0.9, 0.0, body), smoothstep(0.0, 0.16, body) * smoothstep(begins, begins + 280.0, at.x));
}

void fragment() {
	vec2 at = floor(texel) + 0.5;
	float size = 1.0 / (1.0 - (1.0 - 1.0 / bigger) * near_at(at.x));
	float under = at.y - crest_at(at.x);
	float light;
	if (under > 0.0) {
		float left = lip_at(at, size) - at.y;
		left += shreds(at, left, size);
		light = left > 0.0 ? falling(at, under, left, size) : climbing(at, -left, size);
	} else {
		float cloud = noise(vec2(at.x * 0.011, at.y * 0.026)) * 0.55 + noise(vec2(at.x * 0.03, at.y * 0.07)) * 0.3 + noise(vec2(at.x * 0.08, at.y * 0.2)) * 0.15;
		light = 0.30 * smoothstep(0.35, 0.8, cloud);
		light += 0.42 * exp(under / 11.0) * smoothstep(0.3, 0.7, noise(vec2((at.x - at.y * 1.6) * 0.07 + clock * 0.9, at.y * 0.05)));
	}
	light = foot(at, light);
	COLOR = tones[clamp(int(floor(clamp(light, 0.0, 1.0) * FOAM + bayer(at))), 0, 9)];
}
