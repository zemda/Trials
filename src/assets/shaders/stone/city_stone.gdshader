shader_type canvas_item;

// pictures as in stone.gdshader: red and green are the way a pixel faces, blue is its own shade, from 128 on bronze

#include "res://assets/shaders/stone/lamps.gdshaderinc"

// how much of it can be made out in the dark
instance uniform float there = 1.0;
// 1 for a giant, his dark shape is left meanwhile and hides what is behind him
instance uniform float stays = 0.0;
// how bright it gets
instance uniform float most = 1.0;
// how much air is in front of it
instance uniform float air : hint_range(0.0, 1.0) = 0.0;
// veins, pores and rain in the stone, half grey is untouched
uniform sampler2D grain : repeat_enable, filter_nearest;
uniform float worn : hint_range(0.0, 2.0) = 1.0;
// dents, cracks and strokes of the chisel: red and green are the way down, blue is the height
uniform sampler2D relief : repeat_enable, filter_linear;
uniform float carved : hint_range(0.0, 4.0) = 1.6;
// px his eyes are in front of the stone
uniform float front = 150.0;
uniform float gain = 1.6;
uniform vec3 marble : source_color = vec3(0.74, 0.68, 0.55);
uniform vec3 bronze : source_color = vec3(0.36, 0.33, 0.22);
uniform vec3 star : source_color = vec3(0.30, 0.56, 0.58);
uniform vec3 night : source_color = vec3(0.018, 0.034, 0.040);
uniform vec3 haze : source_color = vec3(0.045, 0.075, 0.082);

const float TONES = 40.0;
// a second lamp on the same stone adds this much, and from KNEE on the light runs into its brightest
const float SECOND = 0.25;
const float KNEE = 0.6;
// the same relief once more, larger and turned, so that it is not seen to repeat
const mat2 BROAD = mat2(vec2(0.239, 0.164), vec2(-0.164, 0.239));
const float BROAD_DEEP = 1.38;

varying vec2 from_pivot;
varying flat vec2 pivot;
varying flat mat2 turn;

void vertex() {
	turn = mat2(MODEL_MATRIX[0].xy, MODEL_MATRIX[1].xy);
	pivot = MODEL_MATRIX[3].xy;
	from_pivot = turn * VERTEX;
}

vec2 slope(vec4 cut) {
	return cut.rg * 255.0 / 127.0 - 1.0;
}

void fragment() {
	// most of a picture is air, what is there loses its edge below
	if (texture(TEXTURE, UV).a < 0.5) {
		discard;
	}
	vec2 cell = floor(from_pivot) + 0.5;
	mat2 back = inverse(turn);
	float wide = length(turn[0]);
	vec2 at = back * cell * wide / vec2(textureSize(relief, 0));
	vec4 cut = textureLod(relief, at, 0.0);
	vec2 dent = slope(cut) + BROAD_DEEP * slope(textureLod(relief, BROAD * at, 0.0)) * BROAD;
	float dust = cut.b - 0.5;
	vec4 stone = textureLod(TEXTURE, UV + (back * (cell - from_pivot) + dust * vec2(1.5, 1.0) / wide) * TEXTURE_PIXEL_SIZE, 0.0);
	if (stone.a < 0.5) {
		discard;
	}
	bool metal = stone.b > 0.5;
	vec2 way = stone.rg * 255.0 / 127.0 - 1.0 - dent * carved * (metal ? 0.35 : 1.0);
	way /= max(length(way) / 0.98, 1.0);
	vec3 n = vec3(normalize(turn[0]) * way.x + normalize(turn[1]) * way.y, sqrt(1.0 - dot(way, way)));
	float own = (stone.b - (metal ? 128.0 / 255.0 : 0.0)) * 255.0 / 120.0;
	own *= 1.0 + worn * (textureLod(grain, back * cell / vec2(textureSize(grain, 0)), 0.0).r - 0.5 + dust * min(carved, 0.9));
	float rim = pow(1.0 - n.z, 1.5) * max(dot(n.xy, vec2(-0.62, -0.78)), 0.0);
	float lit = 0.0;
	float beam = 0.0;
	for (int i = 0; i < lamps.length(); i++) {
		if (lamps[i].w == 0.0) {
			break;
		}
		float on = lamp_on(pivot + cell, lamps[i]);
		float one = on * max(dot(n, normalize(vec3(lamps[i].xy - pivot - cell, front))), 0.0);
		lit = max(lit, on);
		beam = max(beam, one) + SECOND * min(beam, one);
	}
	float starlit = own * (0.05 + 0.16 * max(dot(n, vec3(-0.5, -0.7, 0.3)), 0.0) + 0.75 * rim);
	float seen = own * most * (gain * beam + 0.10 * lit);
	seen = min(seen, KNEE) + KNEE * (1.0 - exp(-max(seen - KNEE, 0.0) / KNEE));
	vec3 cold = night + floor(starlit * TONES + 0.5) / TONES * star * there;
	vec3 rgb = mix(cold, haze, air) + floor(seen * TONES + 0.5) / TONES * (metal ? bronze : marble) * (1.0 - 0.5 * air);
	// the shape goes last and comes first, nobody sees it jump
	COLOR = vec4(rgb, max(smoothstep(0.0, 0.5, there), stays));
}
