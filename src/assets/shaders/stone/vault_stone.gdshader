shader_type canvas_item;

// Stone on a sheet of a vista. Its picture is no colour: red and green are the way a pixel faces, blue is how open it lies,
// 128 more in still water, and alpha above one half is the moonlight that falls on it.

#include "res://assets/shaders/stone/gaze_on_sheet.gdshaderinc"

// dents, cracks and strokes of the chisel: red and green are the way down, blue is the height
uniform sampler2D relief : repeat_enable, filter_nearest;
uniform float carved = 1.2;
// how much of his own light comes this far
uniform float most : hint_range(0.0, 1.0) = 0.0;
// how much air is in front of it
uniform float air : hint_range(0.0, 1.0) = 0.0;
uniform vec3 haze : source_color = vec3(0.05, 0.076, 0.108);

const vec3 NIGHT = vec3(0.016, 0.022, 0.034);
const vec3 STAR = vec3(0.40, 0.52, 0.74);
const vec3 MARBLE = vec3(0.70, 0.65, 0.55);
// what still water leaves of the picture in it, and what it has of its own
const vec3 MIRROR = vec3(0.46, 0.54, 0.62);
const vec3 WATER = vec3(0.016, 0.026, 0.038);
// px his eyes are in front of the stone, and px after which half of his light is left
const float FRONT = 120.0;
const float REACH = 150.0;
const float GAIN = 1.7;

varying vec2 on_sheet;

void vertex() {
	on_sheet = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	ivec2 cell = ivec2(UV / TEXTURE_PIXEL_SIZE);
	vec4 stone = texelFetch(TEXTURE, cell, 0);
	if (stone.a < 0.25) {
		discard;
	}
	float shore = 0.0;
	if (stone.b > 0.5) {
		vec4 above = texelFetch(TEXTURE, max(cell - ivec2(0, 1), ivec2(0)), 0);
		shore = step(0.25, above.a) * step(above.b, 0.5);
		float ripple = sin(on_sheet.y * 0.7 + TIME * 1.1) * 0.9 + sin(on_sheet.y * 0.23 - TIME * 0.6) * 1.3;
		cell.x = clamp(cell.x + int(round(ripple)), 0, textureSize(TEXTURE, 0).x - 1);
		vec4 beside = texelFetch(TEXTURE, cell, 0);
		stone = beside.a > 0.25 && beside.b > 0.5 ? beside : stone;
	}
	float wet = step(0.5, stone.b);
	vec3 cut = texture(relief, (floor(on_sheet) + 0.5) / vec2(textureSize(relief, 0))).rgb;
	vec2 drawn = stone.rg * (255.0 / 127.0) - 1.0;
	vec2 bend = (cut.rg * (255.0 / 127.0) - 1.0) * carved * mix(1.0, 0.2, wet);
	vec2 flat_way = drawn - bend;
	flat_way /= max(length(flat_way) / 0.98, 1.0);
	vec3 facing = vec3(flat_way, sqrt(1.0 - dot(flat_way, flat_way)));
	float open = (stone.b * 255.0 - wet * 128.0) / 120.0 * (0.6 + 0.8 * cut.b);
	float moon = max(stone.a * 255.0 - 128.0, 0.0) / 127.0;
	moon *= moon * 2.0 * max(1.0 + 0.9 * dot(vec2(0.35, 0.8), drawn - flat_way), 0.0);
	float dim = 0.05 * (0.45 + 0.8 * max(dot(facing, vec3(-0.35, -0.75, 0.45)), 0.0));
	float look = looked_at(on_sheet);
	vec3 color = NIGHT + STAR * open * (dim + moon * 0.8);
	vec3 to_him = vec3(eyes - on_sheet, FRONT);
	float far = length(to_him);
	float spent = far / REACH;
	spent *= spent;
	color += MARBLE * open * look * most * GAIN * max(dot(facing, to_him) / far, 0.0) / (1.0 + spent * spent);
	color = mix(color, haze, air);
	color = mix(color, color * MIRROR + WATER + STAR * shore * 0.07 * (1.0 + sin(on_sheet.x * 0.6 + TIME * 1.7)), wet);
	COLOR = vec4(color * mix(shade, vec3(1.0), look), 1.0);
}
