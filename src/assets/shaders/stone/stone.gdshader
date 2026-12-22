shader_type canvas_item;

// Stone people. Their picture is no colour: red and green are the way a pixel faces, blue is its own shade, from 128 on it is bronze.
// So the light on them is right at every angle and comes from where he stands. Turned pictures are drawn anew on the pixels of the world.

// 1 in his look, 0 behind his back
instance uniform float look = 0.0;
// where his eyes are
instance uniform vec2 eyes;
// how much of it can be made out in the dark, all of it in his look
instance uniform float there = 1.0;
// less while he is behind it and has to be seen
instance uniform float veil = 1.0;
// how much air is in front of it
instance uniform float air : hint_range(0.0, 1.0) = 0.0;
// veins, pores and rain in the stone, half grey is untouched
uniform sampler2D grain : repeat_enable, filter_nearest;
uniform float worn : hint_range(0.0, 2.0) = 1.0;
// px his eyes are in front of the stone, and px after which half of the light is left
uniform float front = 130.0;
uniform float reach = 430.0;
uniform float gain = 1.45;
uniform vec3 marble : source_color = vec3(0.70, 0.65, 0.55);
uniform vec3 bronze : source_color = vec3(0.27, 0.54, 0.44);
uniform vec3 star : source_color = vec3(0.34, 0.58, 0.62);
uniform vec3 night : source_color = vec3(0.030, 0.052, 0.066);
uniform vec3 haze : source_color = vec3(0.075, 0.115, 0.125);

const float TONES = 40.0;

varying vec2 from_pivot;
varying flat vec2 pivot;
varying flat mat2 turn;

void vertex() {
	turn = mat2(MODEL_MATRIX[0].xy, MODEL_MATRIX[1].xy);
	pivot = MODEL_MATRIX[3].xy;
	from_pivot = turn * VERTEX;
}

float tone(float value) {
	return floor(value * TONES + 0.5) / TONES;
}

void fragment() {
	vec2 cell = floor(from_pivot) + 0.5;
	mat2 back = inverse(turn);
	vec4 stone = textureLod(TEXTURE, UV + back * (cell - from_pivot) * TEXTURE_PIXEL_SIZE, 0.0);
	if (stone.a < 0.5) {
		discard;
	}
	vec2 side = stone.rg * 255.0 / 127.0 - 1.0;
	vec3 n = vec3(turn * side, sqrt(max(1.0 - dot(side, side), 0.0)));
	bool metal = stone.b > 0.5;
	float own = (stone.b - (metal ? 128.0 / 255.0 : 0.0)) * 255.0 / 120.0;
	own *= 1.0 + worn * (textureLod(grain, back * cell / vec2(textureSize(grain, 0)), 0.0).r - 0.5);
	vec3 to_eyes = vec3(eyes - pivot - cell, front);
	float far = length(to_eyes);
	float rim = pow(1.0 - n.z, 1.5) * max(dot(n.xy, vec2(-0.62, -0.78)), 0.0);
	float seen = own * (0.08 + 0.35 * rim + gain * max(dot(n, to_eyes / far), 0.0) / (1.0 + far * far / (reach * reach)));
	float starlit = own * (0.05 + 0.10 * max(dot(n, vec3(-0.5, -0.7, 0.3)), 0.0) + 0.75 * rim);
	vec3 warm = night * 0.8 + tone(seen) * (metal ? bronze : marble);
	vec3 cold = night + tone(starlit) * star * (metal ? vec3(0.7, 1.1, 0.9) : vec3(1.0));
	COLOR = vec4(mix(mix(cold, warm, look), haze, air), mix(there, 1.0, look) * veil);
}
