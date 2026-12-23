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
// 1 opens a soft hole round him in what closes over him
instance uniform float hole = 0.0;
// light that lies on its upper rims in the dark
instance uniform float edge = 0.0;
// how much air is in front of it
instance uniform float air : hint_range(0.0, 1.0) = 0.0;
// where he looks, from -1 to 1: only that side of him is lit. 2 lights all of it
instance uniform float side = 2.0;
// 0 it is grey in the dark, it sleeps
instance uniform float awake : hint_range(0.0, 1.0) = 1.0;
// how bright it gets, what he only runs past less than what he deals with
instance uniform float most = 1.0;
// moonlight on its upper edges, for what comes after him in the dark
instance uniform float moon : hint_range(0.0, 1.0) = 0.0;
// veins, pores and rain in the stone, half grey is untouched
uniform sampler2D grain : repeat_enable, filter_nearest;
uniform float worn : hint_range(0.0, 2.0) = 1.0;
// dents, cracks and strokes of the chisel: red and green are the way down, blue is the height
uniform sampler2D relief : repeat_enable, filter_linear;
uniform float carved : hint_range(0.0, 4.0) = 0.0;
// px his eyes are in front of the stone, and px after which half of the light is left
uniform float front = 130.0;
uniform float reach = 430.0;
uniform float gain = 1.45;
// how much of the light is left right behind him, so that he stands out
uniform float near : hint_range(0.0, 1.0) = 1.0;
uniform vec3 marble : source_color = vec3(0.70, 0.65, 0.55);
uniform vec3 bronze : source_color = vec3(0.27, 0.54, 0.44);
uniform vec3 star : source_color = vec3(0.34, 0.58, 0.62);
uniform vec3 star_on_bronze = vec3(0.7, 1.1, 0.9);
// bare metal is never darker, lit or not
uniform vec3 bare : source_color = vec3(0.0);
// how much of the stars lies on flat stone and on its rims
uniform vec2 starry = vec2(0.10, 0.75);
uniform vec3 night : source_color = vec3(0.030, 0.052, 0.066);
uniform vec3 haze : source_color = vec3(0.075, 0.115, 0.125);
uniform vec3 moonlight : source_color = vec3(0.90, 1.0, 1.0);
// how much more of its stone shows in it
uniform float moonlit = 2.2;

const vec3 GREY = vec3(0.3, 0.5, 0.2);
const float TONES = 40.0;
// the same relief once more, larger and turned, so that it is not seen to repeat
const mat2 BROAD = mat2(vec2(0.239, 0.164), vec2(-0.164, 0.239));
const float BROAD_DEEP = 1.38;
// px the edge of his light is wide, and how far it leans forward above and below him, as in gaze_light
const float SOFT = 46.0;
const float LEAN = 0.24;

// px from him over which it gets as bright as it is
const vec2 AROUND = vec2(20.0, 110.0);

// px under his eyes that are his middle, px round it that are open and closed again, and what is left in it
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

// how far a px of the world lies on the edge towards the sky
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
		// its edges are chipped too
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
		lit *= smoothstep(-SOFT, SOFT, -to_eyes.x * side - abs(to_eyes.y) * LEAN * abs(side) + SOFT * 0.5);
		// brightest where he looks, not where he stands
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
