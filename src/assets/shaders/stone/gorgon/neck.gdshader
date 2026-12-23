shader_type canvas_item;

// The body of one of her snakes, painted on a Line2D that runs from its head on. Scales sit on the round of it, broad plates on the belly.
#include "res://assets/shaders/stone/gorgon/skin.gdshaderinc"

const float WIDTH = 36.0;
const float SADDLE = 46.0;

uniform vec3 back : source_color = vec3(0.060, 0.078, 0.058);
uniform vec3 flank : source_color = vec3(0.120, 0.142, 0.098);
uniform vec3 belly : source_color = vec3(0.36, 0.35, 0.26);
// no WorldPixels paints it, still each pixel is one of the world
uniform bool own_pixels = false;

// 1 the belly lies left of the way out of its head, -1 right of it
instance uniform float roll = 1.0;
// 1 her look would hit this one
instance uniform float called = 0.0;
// 1 its jaws are wide open
instance uniform float gape = 0.0;

// 1 its neck is cracked, and px from its head on that have broken off
instance uniform float cracked = 0.0;
instance uniform float gone = 0.0;

varying vec2 world;
varying vec4 tone;

float own_of(vec2 scale) {
	return textureLod(marble, (floor(scale) * vec2(13.0, 7.0) + 0.5).yx / 512.0, 0.0).b;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tone = COLOR;
}

void fragment() {
	vec2 uv = UV;
	if (own_pixels) {
		vec2 off = (floor(world) + 0.5 - world) / vec2(dFdx(world.x), dFdy(world.y));
		uv += dFdx(UV) * off.x + dFdy(UV) * off.y;
	}
	float s = max(uv.x * WIDTH, 0.0);
	float breath = turned > 0.0 ? 0.0 : 0.035 * sin(s * 0.045 - clock * 2.2);
	float wide = (8.2 + 3.3 * smoothstep(4.0, 26.0, s) + 5.0 * smoothstep(120.0, 240.0, s)) * (1.0 + breath);
	float x = (0.5 - uv.y) * WIDTH / wide;
	if (abs(x) >= 1.0) {
		discard;
	}
	vec3 stone = textureLod(marble, world / 512.0, 0.0).rgb;
	if (gone > 0.0 && s < gone + (stone.r - 0.5) * 60.0 + 14.0 * sin(uv.y * 9.0)) {
		discard;
	}
	float inside = stone_at(world, stone.g);
	vec2 out_of = -normalize(vec2(dFdx(UV.y), dFdy(UV.y)));
	vec2 away = vec2(-out_of.y, out_of.x);
	float z = sqrt(1.0 - x * x);
	// it turns round its own length while its head does
	float round_it = asin(x) + PI * 0.5 * (1.0 - mix(-1.0, roll, smoothstep(420.0, 60.0, s)));
	// 1 the middle of its belly, -1 that of its back
	float low = sin(round_it);
	float u = s / 6.4 + 3.2 * (1.0 - exp(-s / 60.0));
	float v = round_it * 12.0 / TAU;
	vec2 scale = vec2(u + v * 0.5, u - v * 0.5);
	vec2 in_scale = fract(scale) - 0.5;
	float own = own_of(scale);
	float free = in_scale.x + in_scale.y;
	float gap = smoothstep(0.5, 0.30, max(in_scale.x, in_scale.y)) * (0.6 + 0.4 * smoothstep(-0.5, -0.42, min(in_scale.x, in_scale.y)));
	float under = smoothstep(0.41, 0.58, low + 0.1 * (own - 0.5));
	float ring = fract(s / 5.6);
	float plate = smoothstep(0.0, 0.22, ring) * (1.0 - 0.45 * ring);

	Skin skin;
	float bow = x + (in_scale.x - in_scale.y) * 0.8 * (1.0 - under) * z;
	float tilt = mix(free * 0.55, (ring - 0.5) * 0.5, under);
	skin.n = normalize(vec3(out_of * bow + away * tilt, z));
	skin.shade = mix(gap * (0.72 + 0.28 * free + 0.25 * (own - 0.5)), plate, under) * (0.62 + 0.38 * z);
	float wave = s + 7.0 * sin(s * 0.031);
	float saddle = 0.5 + 0.5 * cos(wave * TAU / SADDLE) - 0.35 * abs(low + 0.48);
	skin.paint = mix(flank, back, smoothstep(0.48, -0.48, low)) * (0.72 + 0.56 * own);
	skin.paint *= (1.0 - 0.62 * smoothstep(0.35, 0.75, saddle + 0.5 * (own - 0.5))) * (1.0 + 0.45 * smoothstep(0.2, 0.0, abs(saddle - 0.42)));
	skin.paint = mix(skin.paint, belly * (0.8 + 0.3 * stone.b), under);
	skin.gleam = 0.42;
	skin.sharp = 20.0;
	skin.glow = vec3(0.0);
	if (inside >= 0.0) {
		skin = stony(skin, stone);
		float joint = min(abs(stone.b - 0.42), abs(stone.r - 0.5));
		skin.paint *= 1.0 - 0.9 * cracked * smoothstep(190.0, 150.0, s) * smoothstep(0.035, 0.012, joint);
	} else {
		float runs = 0.5 + 0.5 * cos(s * 0.035 - clock * 5.0);
		skin.glow = inside > -seam ? HERS : HERS * called * runs * runs * (0.1 + 0.5 * z) * gap * (0.4 + own);
		skin.glow += rim(out_of.y * x) * (0.6 + 1.6 * gap);
		skin.glow += comes_near(skin, gape) * gap * smoothstep(320.0, 0.0, s);
	}
	COLOR = vec4(in_light(skin, vec3(world, 10.0 + wide * z)), 1.0) * tone;
}
