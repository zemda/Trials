shader_type canvas_item;
render_mode blend_disabled;

// A wave as high as the sky, seen from under it: it breaks from the left, there it has already come down.
// Its lip falls, the water under it climbs, drawn in the texels of its plane.
uniform float clock = 0.0;
// from the depth of the water to its foam
uniform vec4 tones[10] : source_color;
// where the streaks of its face come from, far below the town
uniform vec2 root = vec2(560.0, 620.0);
// e-folds a second
uniform float climb = 0.05;
// where the storm shines through it, middle and reach
uniform vec4 shine_a = vec4(230.0, 130.0, 260.0, 130.0);
uniform vec4 shine_b = vec4(780.0, 100.0, 300.0, 130.0);
// the place where it hits the harbour and one over its reach
uniform vec4 burst = vec4(-226.0, 236.0, 0.0072, 0.0050);
// what it carries, drawn dark on clear, and where the drawing lies
uniform sampler2D drowned : hint_default_transparent, filter_nearest, repeat_disable;
uniform vec4 drowned_at = vec4(108.0, -36.0, 700.0, 240.0);

uniform vec2 corner = vec2(-340.0, -180.0);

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
	float along = clamp((x + 345.0) / 400.0, 0.0, 1.0);
	return 92.0 - 236.0 * along * along * (1.55 - 0.55 * along) + 10.0 * noise(vec2(x * 0.021 - clock * 0.10, 4.0)) + 3.0 * noise(vec2(x * 0.09 - clock * 0.5, 9.0));
}

// the lower end of what falls over from the crest, long where the wave is broken, with claws that lean the way it breaks
float lip_at(vec2 at) {
	float along = clamp((at.x + 250.0) / 640.0, 0.0, 1.0);
	float line = 236.0 - 292.0 * (1.0 - pow(1.0 - along, 2.3));
	float drop = at.y - line;
	float x = at.x + 0.30 * drop + 0.0035 * drop * abs(drop);
	float swell = noise(vec2(x * 0.017 - clock * 0.07, 2.0));
	float claw = 1.0 - abs(noise(vec2(x * 0.040 - clock * 0.12, 5.0)) * 2.0 - 1.0);
	float nail = 1.0 - abs(noise(vec2(x * 0.13 - clock * 0.25, 7.0)) * 2.0 - 1.0);
	return line - 40.0 + 52.0 * swell + 34.0 * claw * claw * claw + 17.0 * nail * nail * nail + 6.0 * noise(vec2(x * 0.45, clock * 1.3));
}

// what tears off the lip and comes down, as far as it moves the edge at a place
float shreds(vec2 at, float left) {
	if (abs(left) > 26.0) {
		return 0.0;
	}
	float x = at.x - 0.30 * left;
	return 30.0 * (noise(vec2(x * 0.11, at.y * 0.040 - clock * 2.6)) - 0.5) + 14.0 * (noise(vec2(x * 0.27, at.y * 0.085 - clock * 6.2)) - 0.5);
}

float falling(vec2 at, float under, float left) {
	float x = at.x + 0.30 * under;
	float veil = noise(vec2(x * 0.10, under * 0.012 - clock * 0.9)) * 0.45 + noise(vec2(x * 0.31, under * 0.022 - clock * 1.5)) * 0.35 + noise(vec2(x * 0.75, under * 0.05 - clock * 2.6)) * 0.20;
	// thinnest where it bends over, there the light comes through
	float thin = exp(-pow((under - 13.0) / 20.0, 2.0));
	float light = 0.26 + 0.42 * veil * (0.45 + 0.55 * smoothstep(120.0, 0.0, under)) + 0.34 * thin;
	float torn = noise(vec2(at.x * 0.24, under * 0.16 - clock * 2.4));
	light += 0.55 * smoothstep(26.0, 0.0, left) * smoothstep(0.22, 0.62, veil * 0.6 + torn * 0.55);
	return max(light, 1.0 - under / 3.0);
}

float climbing(vec2 at, float below) {
	vec2 from = at - root;
	float up = log(length(from));
	// it leans over the town, so the streaks bend with the height
	float way = atan(from.x, -from.y) + 0.22 * (up - 5.6);
	float run = clock * climb;
	float pull = noise(vec2(way * 26.0, up * 2.2 - run * 2.2)) * 0.5 + noise(vec2(way * 74.0, up * 4.0 - run * 4.0)) * 0.32 + noise(vec2(way * 190.0, up * 8.0 - run * 8.0)) * 0.18;
	vec2 a = (at - shine_a.xy) / shine_a.zw;
	vec2 b = (at - shine_b.xy) / shine_b.zw;
	float light = 0.22 + 0.36 * exp(-dot(a, a)) + 0.34 * exp(-dot(b, b));
	light *= 0.42 + 1.16 * pull;
	vec2 bent = at - drowned_at.xy + vec2(9.0 * (pull - 0.5), 0.0);
	light *= 1.0 - 0.82 * texture(drowned, bent / drowned_at.zw).a;
	// foam drawn out to threads
	vec2 flow = vec2(way * 21.0, (up - run) * 2.6);
	flow.x += 1.2 * noise(vec2(way * 9.0, (up - run) * 6.0));
	float some = smoothstep(0.42, 0.75, noise(flow * vec2(0.33, 0.9) + 31.0));
	float thread = abs(noise(flow * vec2(2.6, 1.25)) - 0.5) + 0.7 * abs(noise(flow * vec2(6.1, 2.4) + 11.0) - 0.5);
	light += (0.08 + 0.40 * light) * some * smoothstep(0.12, 0.02, thread);
	// the lip throws its shadow into the hollow
	return light * smoothstep(-8.0, 78.0, below) + 0.015;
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
		float cloud = noise(vec2(at.x * 0.011, at.y * 0.026)) * 0.55 + noise(vec2(at.x * 0.03, at.y * 0.07)) * 0.3 + noise(vec2(at.x * 0.08, at.y * 0.2)) * 0.15;
		light = 0.30 * smoothstep(0.35, 0.8, cloud);
		// the wind takes a veil off the crest
		light += 0.42 * exp(under / 11.0) * smoothstep(0.3, 0.7, noise(vec2((at.x - at.y * 1.6) * 0.07 + clock * 0.9, at.y * 0.05)));
	}
	// where it hits the harbour
	vec2 out_of = at - burst.xy;
	float far = length(out_of * burst.zw);
	if (far < 1.7 && out_of.y < 30.0) {
		float swirl = noise(at * 0.022 + vec2(3.0, clock * 0.5)) - 0.5;
		// the outer drops lag behind and fall to the sides
		float way = atan(out_of.x, -out_of.y) * (1.0 - 0.24 * far) + 0.42 * swirl;
		float jet = 0.60 + 0.46 * noise(vec2(way * 3.1 + 7.0, clock * 0.32));
		float claw = 1.0 - abs(noise(vec2(way * 8.0, clock * 0.45 + 4.0)) * 2.0 - 1.0);
		jet += 0.22 * claw * claw * claw;
		float flying = noise(vec2(way * 22.0, far * 4.5 - clock * 1.1)) * 0.42 + noise(vec2(way * 52.0, far * 9.0 - clock * 1.9)) * 0.34 + noise(vec2(way * 110.0, far * 17.0 - clock * 3.0)) * 0.24;
		float body = 1.0 - far / jet + 0.62 * (flying - 0.5);
		light = mix(light, 0.16 + 0.66 * flying + 0.30 * smoothstep(0.34, 0.0, body), smoothstep(0.0, 0.08, body));
	}
	COLOR = tones[clamp(int(floor(clamp(light, 0.0, 1.0) * FOAM + bayer(at))), 0, 9)];
}
