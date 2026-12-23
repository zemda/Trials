// One piece of her head or of a snake's. Left half of its picture: the way a pixel faces and the light it gets,
// right half: how near it is, what it is and how dark it is painted. WorldPixels paints it, each pixel is one of the world.

#include "res://assets/shaders/stone/gorgon/skin.gdshaderinc"

const float HAIR = 0.45;
const float FLESH = 0.65;
const float TOOTH = 0.82;
const float BALL = 0.95;

#ifdef VIPER
const vec3 SMOOTH = vec3(0.195, 0.230, 0.160);
const vec3 SCALED = SMOOTH;
const vec3 WET = vec3(0.26, 0.045, 0.055);
const vec3 BONE = vec3(0.66, 0.62, 0.52);
// of its jaws in the picture of its head, and how far they open
const vec2 HINGE = vec2(26.0, 29.5);
const float OPENS_BY = 0.95;
#else
const vec3 SMOOTH = vec3(0.155, 0.170, 0.158);
const vec3 SCALED = vec3(0.085, 0.105, 0.088);
const vec3 WET = vec3(0.13, 0.040, 0.045);
const vec3 BONE = vec3(0.40, 0.37, 0.30);
#endif

// px her snakes sway at the top of the picture, and the height below which they do not
uniform vec2 sways = vec2(3.0, 130.0);

varying vec2 world;
varying vec4 tone;
// where the x and the y of the picture point to
varying vec2 right;
varying vec2 down;

// her paint, how much of it glows is in glows
vec3 iris(vec3 n, vec3 at, out float glows) {
	vec2 to = (eyes - at.xy) / 900.0;
	vec3 look = normalize(vec3(-0.50 + 0.3 * clamp(to.x + 0.4, -0.5, 0.5), 0.30 + 0.35 * clamp(to.y, -0.6, 0.8), 0.72));
	vec3 aside = normalize(cross(vec3(0.0, 1.0, 0.0), look));
	vec2 on = vec2(dot(n, aside), dot(n, cross(look, aside)));
	float ring = length(on);
	float fibre = textureLod(marble, vec2(atan(on.y, on.x) * 0.9, ring * 0.12), 0.0).g;
	float slit = smoothstep(0.012, 0.035, abs(on.x) - 0.055 * (1.0 - on.y * on.y / 0.19));
	glows = dot(n, look) > 0.0 ? smoothstep(0.49, 0.43, ring) * slit : 0.0;
	vec3 gold = mix(vec3(1.0, 0.86, 0.42), vec3(0.90, 0.46, 0.07), smoothstep(0.06, 0.27, ring));
	gold = mix(gold, vec3(0.34, 0.11, 0.02), smoothstep(0.27, 0.46, ring)) * (0.40 + 0.95 * fibre);
	float veins = 1.0 - textureLod(marble, at.xy / vec2(190.0, 110.0), 0.0).r;
	return mix(mix(vec3(0.072, 0.047, 0.026), vec3(0.075, 0.012, 0.008), veins) * smoothstep(0.44, 0.60, ring), gold, glows);
}

void vertex() {
	float turn = 0.0;
#ifdef OPENS
	UV = VERTEX / wide * vec2(0.5, 1.0);
	float lip = smoothstep(0.0, 74.0, corner.x - VERTEX.x);
	float low = smoothstep(0.0, 80.0, VERTEX.y - corner.y);
	turn = -opens * 0.26 * (1.0 - (1.0 - lip) * (1.0 - low));
	vec2 arm = VERTEX - joint;
	VERTEX = joint + vec2(arm.x * cos(turn) - arm.y * sin(turn), arm.x * sin(turn) + arm.y * cos(turn));
#endif
	mat2 way = mat2(MODEL_MATRIX[0].xy, MODEL_MATRIX[1].xy);
	right = way * vec2(cos(turn), sin(turn));
	down = way * vec2(-sin(turn), cos(turn));
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tone = COLOR;
}

void fragment() {
	vec2 uv = UV;
#ifndef VIPER
	float free = sways.x * smoothstep(sways.y, 0.0, uv.y / TEXTURE_PIXEL_SIZE.y);
	if (free > 0.0) {
		uv += free * vec2(sin(clock * 0.9 + world.y * 0.045), cos(clock * 0.7 + world.x * 0.04)) * TEXTURE_PIXEL_SIZE;
	}
#endif
	vec4 form = textureLod(TEXTURE, uv, 0.0);
	if (form.a > 0.0 && uv.x < 0.4999) {
		vec3 stone = vec3(0.0);
		if (turned > 0.0) {
			stone = textureLod(marble, world / 512.0, 0.0).rgb;
		}
		float inside = stone_at(world, stone.g);
		vec3 what = textureLod(TEXTURE, uv + vec2(0.5, 0.0), 0.0).rgb;
		vec3 at = vec3(world, what.r * 350.0 - 200.0);
		Skin skin;
		vec2 way = form.rg * (255.0 / 127.0) - 1.0;
		skin.n = normalize(vec3(right * way.x + down * way.y, sqrt(max(1.0 - dot(way, way), 0.0))));
		skin.shade = form.b;
		skin.glow = vec3(0.0);
		float scales = min(what.g / 0.35, 1.0);
		skin.paint = mix(SMOOTH, SCALED, scales) * (1.0 - 0.75 * what.b);
		skin.gleam = 0.15 + 0.15 * scales;
		skin.sharp = 12.0 + 16.0 * scales;
		if (what.g > BALL) {
			float glows = 1.0 - what.b;
#ifdef VIPER
			skin.paint = vec3(1.0, 0.72, 0.25) * glows;
			skin.glow = HERS * glows * (0.35 + 0.8 * gape);
#else
			skin.paint = iris(skin.n, at, glows);
			skin.glow = skin.paint * HERS * lids * (0.12 + 1.15 * glows) * smoothstep(0.1, 0.7, form.b);
			skin.paint *= mix(0.1, 1.0 - 0.8 * glows, lids);
#endif
			skin.gleam = 0.9;
			skin.sharp = 160.0;
		} else if (what.g > TOOTH) {
			skin.paint = BONE;
			skin.gleam = 0.55;
			skin.sharp = 40.0;
#ifdef VIPER
			form.a *= step(uv.y * 48.0, 30.0 + 24.0 * gape);
			skin.glow = BONE * 0.45 * gape * form.b;
#endif
		} else if (what.g > FLESH) {
			skin.paint = WET;
			skin.gleam = 0.45;
			skin.sharp = 34.0;
#ifdef VIPER
			vec2 arm = uv * vec2(152.0, 48.0) - HINGE;
			form.a *= step(atan(arm.y, arm.x), OPENS_BY * gape);
			skin.glow = WET * 1.3 * gape * form.b;
#endif
		} else if (what.g > HAIR) {
			skin.paint = vec3(0.080, 0.098, 0.074) * (1.25 - 0.95 * what.b);
			skin.gleam = 0.26;
			skin.sharp = 26.0;
		}
#ifdef VIPER
		skin.glow += HERS * called * 0.4 * form.b * skin.n.z + comes_near(skin, gape) * form.b;
		skin.glow += what.g > FLESH ? vec3(0.0) : 2.0 * rim(skin.n.y) * form.b;
#endif
		if (inside >= 0.0) {
			skin = stony(skin, stone);
		} else if (inside > -seam) {
			skin.glow = HERS * vec3(1.0, 1.1, 1.0);
		}
		COLOR = vec4(in_light(skin, at), form.a) * tone;
	} else {
		discard;
	}
}
