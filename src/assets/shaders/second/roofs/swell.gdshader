shader_type canvas_item;
render_mode blend_disabled;

// the wave on its way through the town: a hill of water with houses in it. Where it is hollow a street climbs its face
uniform float clock = 0.0;
uniform vec4 tones[10] : source_color;
// its surface from left to right
uniform vec2 surface[12];
uniform float choppy = 1.0;
// how light it is deep inside, how much more under its surface, how white it breaks
uniform float deep = 0.13;
uniform float shallow = 0.24;
uniform float foam = 0.52;
// where it is calmer: x, one over its reach, by how much
uniform vec3 quiet = vec3(0.0);
// it runs along its surface or climbs
uniform bool climbs = false;
// red: the lamps of what it has swallowed, alpha: its shadow. x, y, width, height, a width below 0 turns it over
uniform sampler2D drowned : hint_default_transparent, filter_nearest, repeat_disable;
uniform vec4 drowned_at[5];
// how light their lamps are
uniform float lamps = 1.0;
// where light comes through it: x, y, one over its reach
uniform vec4 shines[5];
uniform float strong[5];
// the axis of its hollow, half its width and height
uniform vec4 hollow = vec4(0.0);
// degrees from its foot over its back to the end of its lip
uniform float tip = 238.0;

const float FOAM = 9.0;
const vec3 LAMP = vec3(0.34, 0.30, 0.15);

varying vec2 texel;

void vertex() {
	texel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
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

float surface_at(float x) {
	int k = 0;
	for (int i = 1; i < 11; i++) {
		if (x >= surface[i].x) {
			k = i;
		}
	}
	vec2 a = surface[k];
	vec2 b = surface[k + 1];
	vec2 before = surface[max(k - 1, 0)];
	vec2 after = surface[min(k + 2, 11)];
	float wide = max(b.x - a.x, 1.0);
	float t = clamp((x - a.x) / wide, 0.0, 1.0);
	float from = (b.y - before.y) / max(b.x - before.x, 1.0) * wide;
	float to = (after.y - a.y) / max(after.x - a.x, 1.0) * wide;
	float s = 1.0 - t;
	return a.y * (1.0 + 2.0 * t) * s * s + from * t * s * s + b.y * t * t * (3.0 - 2.0 * t) - to * t * t * s;
}

float body(vec2 at, float under) {
	vec2 way = climbs ? vec2(-at.y * 0.8, at.x * 0.55 + 0.16 * at.y) : vec2(at.x + 0.35 * under, under);
	float run = noise(vec2(way.x * 0.007 - clock * 0.20, way.y * 0.045 + 9.0)) * 0.42 + noise(vec2(way.x * 0.019 - clock * 0.42, way.y * 0.11)) * 0.33 + noise(vec2(way.x * 0.05 - clock * 0.9, way.y * 0.26)) * 0.25;
	float off = (at.x - quiet.x) * quiet.y;
	float loud = 1.0 - quiet.z * exp(-off * off);
	float light = deep + shallow * loud * exp(-under / 70.0);
	for (int i = 0; i < 5; i++) {
		vec2 a = (at - shines[i].xy) * shines[i].zw;
		light += strong[i] * exp(-dot(a, a));
	}
	light *= 0.25 + 1.5 * run;
	light += loud * (0.05 + 0.25 * exp(-under / 90.0)) * smoothstep(0.07, 0.01, abs(noise(vec2(way.x * 0.011 - clock * 0.3, way.y * 0.10 + 20.0)) - 0.5));
	return light + foam * loud * exp(-under / 5.0) * (0.35 + 0.9 * noise(vec2(at.x * 0.13 - clock * 1.4, under * 0.3)));
}

// the inside of its hollow, water runs up it and over, thin where it curls
float face(float rho, float way, float left) {
	float far = log(rho);
	float run = way * 0.055 - clock * 0.30;
	float rings = noise(vec2(run * 0.9, far * 9.0 + 40.0)) * 0.5 + noise(vec2(run * 2.1 + 7.0, far * 21.0 + 60.0)) * 0.3 + noise(vec2(run * 4.4, far * 47.0 + 140.0)) * 0.2;
	float thread = abs(noise(vec2(run * 1.5 + 3.0, far * 30.0 + 80.0)) - 0.5);
	float thin = smoothstep(70.0, 225.0, way);
	float light = (0.15 + 0.46 * thin * smoothstep(0.2, 0.95, rho)) * (0.40 + 1.2 * rings);
	light += 0.20 * (0.25 + thin) * smoothstep(0.10, 0.02, thread) * smoothstep(0.35, 0.9, rho);
	return light + 0.50 * smoothstep(9.0, 0.0, left) * (0.35 + 0.9 * noise(vec2(way * 0.5 - clock * 2.0, rho * 40.0))) * smoothstep(0.12, 0.5, rho);
}

void fragment() {
	vec2 at = floor(texel) + 0.5;
	float order = bayer(at);
	float waves = choppy * (14.0 * (noise(vec2(at.x * 0.012 - clock * 0.08, 3.0)) - 0.5) + 5.0 * (noise(vec2(at.x * 0.05 - clock * 0.3, 8.0)) - 0.5));
	float under = at.y - surface_at(at.x) - waves;
	float light = -1.0;
	float lamp = 0.0;
	float rho = 9.0;
	if (hollow.z > 0.0) {
		vec2 from = (at - hollow.xy) / hollow.zw;
		rho = length(from);
		float way = degrees(atan(-from.x, from.y));
		way += way < -70.0 ? 360.0 : 0.0;
		float end = tip - 26.0 * (1.0 - rho) + 10.0 * (noise(vec2(rho * 16.0, clock * 1.1)) - 0.5) + 6.0 * (noise(vec2(rho * 46.0, clock * 2.3 + 5.0)) - 0.5);
		if (rho <= 0.985) {
			// far down there is only mist
			if (way > 0.0 && way < end && smoothstep(0.16, 0.62, rho) * smoothstep(2.0, 46.0, way) > order) {
				light = face(rho, way, end - way);
			}
		} else {
			float claw = 1.0 - abs(noise(vec2(rho * 21.0, clock * 0.5 + 2.0)) * 2.0 - 1.0);
			float reach = tip + 4.0 + 15.0 * claw * claw * claw + 7.0 * (noise(vec2(rho * 60.0, clock * 1.7)) - 0.3);
			float lid = 1.25 - waves / hollow.w - 0.25 * smoothstep(178.0, tip + 4.0, way);
			if (at.x >= hollow.x && way > 100.0) {
				under = rho < lid && way < reach ? (lid - rho) * hollow.w : -1.0;
			}
			if (under > 0.0) {
				light = body(at, under);
				float ring = (rho - 1.15) / 0.055;
				float boils = exp(-ring * ring) * smoothstep(-30.0, 30.0, way) * step(way, 205.0);
				light += 0.46 * boils * smoothstep(0.35, 0.75, noise(vec2(way * 0.32 - clock * 0.7, rho * 34.0 + 3.0)) * 0.6 + noise(vec2(way * 0.9 - clock * 1.6, rho * 80.0)) * 0.4);
				light += 0.60 * smoothstep(14.0, 0.0, reach - way) * (0.35 + 0.8 * noise(vec2(rho * 44.0, way * 0.25 - clock * 2.0))) * smoothstep(150.0, 190.0, way);
			}
		}
	} else if (under > 0.0) {
		light = body(at, under);
	}
	if (light < 0.0) {
		discard;
	}
	if (rho > 0.985) {
		vec2 bent = at + vec2(7.0 * (noise(vec2(at.x * 0.03, at.y * 0.05 - clock * 0.4)) - 0.5), 0.0);
		for (int i = 0; i < 5; i++) {
			vec2 place = (bent - drowned_at[i].xy) / drowned_at[i].zw;
			if (place.x > 0.0 && place.x < 1.0 && place.y > 0.0 && place.y < 1.0) {
				vec4 lost = texture(drowned, place);
				light *= 1.0 - 0.62 * lost.a;
				lamp = max(lamp, lost.r * lost.a);
			}
		}
	}
	COLOR = tones[clamp(int(floor(clamp(light, 0.0, 1.0) * FOAM + order)), 0, 9)];
	COLOR.rgb += LAMP * lamps * (floor(lamp * 3.0 + order) / 3.0) * step(0.1, lamp);
}
