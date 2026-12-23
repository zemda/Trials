shader_type canvas_item;

#include "res://assets/shaders/stone/gaze_edge.gdshaderinc"

// red and green are the way a pixel faces, blue its shade, from 128 on it is bronze

instance uniform float look = 0.0;
instance uniform vec2 eyes;
instance uniform float there = 1.0;
instance uniform float veil = 1.0;
instance uniform float hole = 0.0;
instance uniform float edge = 0.0;
instance uniform float air : hint_range(0.0, 1.0) = 0.0;
instance uniform float side = 2.0;
instance uniform float awake : hint_range(0.0, 1.0) = 1.0;
instance uniform float most = 1.0;
instance uniform float moon : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D grain : repeat_enable, filter_nearest;
uniform float worn : hint_range(0.0, 2.0) = 1.0;
uniform sampler2D relief : repeat_enable, filter_linear;
uniform float carved : hint_range(0.0, 4.0) = 0.0;
uniform float front = 130.0;
uniform float reach = 430.0;
uniform float gain = 1.45;
uniform float near : hint_range(0.0, 1.0) = 1.0;
uniform vec3 marble : source_color = vec3(0.70, 0.65, 0.55);
uniform vec3 bronze : source_color = vec3(0.27, 0.54, 0.44);
uniform vec3 star : source_color = vec3(0.34, 0.58, 0.62);
uniform vec3 star_on_bronze = vec3(0.7, 1.1, 0.9);
uniform vec3 bare : source_color = vec3(0.0);
uniform vec2 starry = vec2(0.10, 0.75);
uniform vec3 night : source_color = vec3(0.030, 0.052, 0.066);
uniform vec3 haze : source_color = vec3(0.075, 0.115, 0.125);
uniform vec3 moonlight : source_color = vec3(0.90, 1.0, 1.0);
uniform float moonlit = 2.2;

const vec3 GREY = vec3(0.3, 0.5, 0.2);
const float TONES = 40.0;
const mat2 BROAD = mat2(vec2(0.239, 0.164), vec2(-0.164, 0.239));
const float BROAD_DEEP = 1.38;

const vec2 AROUND = vec2(20.0, 110.0);

const float HEART = 7.0;
const vec2 OPEN = vec2(17.0, 29.0);
const float LEFT = 0.15;
const vec3 EDGE = vec3(0.4, 0.47, 0.64);

varying vec2 from_pivot;
varying flat vec2 pivot;
varying flat mat2 turn;
varying flat float shown;

void vertex() {
	turn = mat2(MODEL_MATRIX[0].xy, MODEL_MATRIX[1].xy);
	pivot = MODEL_MATRIX[3].xy;
	from_pivot = turn * VERTEX;
	shown = COLOR.a;
}

float tone(float value) {
	return floor(value * TONES + 0.5) / TONES;
}

vec2 slope(vec4 cut) {
	return cut.rg * 255.0 / 127.0 - 1.0;
}

float moon_edge(float over, float higher, float left, float right) {
	return max(1.0 - step(0.5, over), max(0.45 * (1.0 - step(0.5, higher)), 0.8 * (1.0 - step(0.5, min(left, right)))));
}

void fragment() {
	vec2 cell = floor(from_pivot) + 0.5;
	mat2 back = inverse(turn);
	vec2 from_corner = back * (cell - from_pivot);
	vec2 dent = vec2(0.0);
	float dust = 0.0;
	vec4 stone = textureLod(TEXTURE, UV + from_corner * TEXTURE_PIXEL_SIZE, 0.0);
	if (stone.a < 0.5) {
		discard;
	}
	if (carved > 0.0) {
		float wide = length(turn[0]);
		vec2 at = back * cell * wide / vec2(textureSize(relief, 0));
		vec4 cut = textureLod(relief, at, 0.0);
		dent = slope(cut) + BROAD_DEEP * slope(textureLod(relief, BROAD * at, 0.0)) * BROAD;
		dust = cut.b - 0.5;
		stone = textureLod(TEXTURE, UV + (from_corner + dust * vec2(3.0, 2.1) / wide) * TEXTURE_PIXEL_SIZE, 0.0);
		if (stone.a < 0.5) {
			discard;
		}
	}
	bool metal = stone.b > 0.5;
	vec2 way = stone.rg * 255.0 / 127.0 - 1.0 - dent * carved * (metal ? 0.35 : 1.0);
	way /= max(length(way) / 0.98, 1.0);
	vec3 n = vec3(normalize(turn[0]) * way.x + normalize(turn[1]) * way.y, sqrt(1.0 - dot(way, way)));
	float own = (stone.b - (metal ? 128.0 / 255.0 : 0.0)) * 255.0 / 120.0;
	own *= 1.0 + worn * (textureLod(grain, back * cell / vec2(textureSize(grain, 0)), 0.0).r - 0.5 + dust * min(carved, 0.9));
	vec3 to_eyes = vec3(eyes - pivot - cell, front);
	float far = length(to_eyes);
	float rim = pow(1.0 - n.z, 1.5) * max(dot(n.xy, vec2(-0.62, -0.78)), 0.0);
	float beam = gain * max(dot(n, to_eyes / far), 0.0) / (1.0 + far * far / (reach * reach));
	float lit = look;
	if (abs(side) <= 1.0) {
		lit *= looked_at(-to_eyes.xy, side);
		beam *= 0.12 + 0.88 * smoothstep(-0.1, 0.92, dot(-to_eyes / far, normalize(vec3(side, 0.0, -0.42))));
	}
	beam *= mix(near, 1.0, smoothstep(AROUND.x, AROUND.y, length(to_eyes.xy)));
	float seen = own * most * (0.08 + 0.35 * rim + beam);
	float starlit = own * (0.05 + starry.x * max(dot(n, vec3(-0.5, -0.7, 0.3)), 0.0) + starry.y * rim);
	vec3 warm = night * 0.8 + tone(seen) * (metal ? bronze : marble);
	vec3 cold = night + tone(starlit * (1.0 + moonlit * moon)) * mix(vec3(dot(star, GREY)), star, awake) * (metal ? star_on_bronze : vec3(1.0));
	cold += edge * smoothstep(0.2, 0.5, rim) * EDGE;
	vec3 rgb = mix(cold, warm, lit);
	if (metal) {
		rgb = max(rgb, bare * own);
	}
	if (moon > 0.0) {
		vec2 at = UV + from_corner * TEXTURE_PIXEL_SIZE;
		vec2 down = back * vec2(0.0, 1.0) * TEXTURE_PIXEL_SIZE;
		vec2 across = back * vec2(1.0, 0.0) * TEXTURE_PIXEL_SIZE;
		float open_sky = moon_edge(textureLod(TEXTURE, at - 2.0 * down, 0.0).a, textureLod(TEXTURE, at - 3.0 * down, 0.0).a,
			textureLod(TEXTURE, at - across, 0.0).a, textureLod(TEXTURE, at + across, 0.0).a);
		rgb = mix(rgb, moonlight, open_sky * moon * (1.0 - lit));
	}
	float open = hole * (1.0 - smoothstep(OPEN.x, OPEN.y, length(to_eyes.xy + vec2(0.0, HEART))));
	COLOR = vec4(mix(rgb, haze, air), mix(max(there, moon), 1.0, lit) * veil * shown * mix(1.0, LEFT, open));
}
