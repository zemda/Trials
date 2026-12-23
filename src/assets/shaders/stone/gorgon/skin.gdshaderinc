// Her skin in the light of the hall: his look is cold and uncovers her, her own eyes are gold. What is stone has no gleam left.

#include "res://assets/shaders/stone/gaze_edge.gdshaderinc"

const vec3 HIS = vec3(0.74, 0.78, 0.86);
const vec3 HERS = vec3(1.0, 0.70, 0.27);
const vec3 STARRY = vec3(0.16, 0.195, 0.30);
const vec3 NIGHT = vec3(0.012, 0.015, 0.028);
const vec3 SKY = vec3(-0.45, -0.75, 0.48);
const vec3 SKY_GLINT = vec3(-0.262, -0.436, 0.861);
// from her near eye to the far one
const vec3 OTHER = vec3(-129.0, 0.0, -66.0);
// what comes down at him comes out of the dark into this
const vec3 NEARER = vec3(0.46, 0.54, 0.70);
// from where the hall she lights up shines back
const vec3 HALL = vec3(0.60, -0.38, 0.70);

uniform sampler2D marble : repeat_enable, filter_nearest;
// his eyes, where he looks, her eye and how near it is, how far her eyes are open
uniform vec2 eyes = vec2(-10000.0, 0.0);
uniform float side = 1.0;
uniform vec3 her = vec3(0.0, 0.0, 112.0);
uniform float lids = 0.0;
// how much darker what lies right behind him is
uniform float near : hint_range(0.0, 1.0) = 0.5;
// how much of the light of the hall it gets while she looks, 0 gets that of her far eye
uniform float bounce = 0.0;
// s she has lived
uniform float clock = 0.0;
// px of gold where the stone ends
uniform float seam = 14.0;
// place and px around it that are stone
instance uniform vec2 from;
instance uniform float turned = 0.0;

struct Skin {
	vec3 n;
	vec3 paint;
	float shade;
	// how strong and how sharp it gleams
	float gleam;
	float sharp;
	// light of its own
	vec3 glow;
};

float his_light(vec2 at) {
	vec2 lit = clamp((reach_of(side) + (at.x - eyes.x) * vec2(-1.0, 1.0)) / 120.0 + 0.5, 0.0, 1.0);
	return lit.x * lit.y;
}

// half the way between the light and the picture
float glint(Skin skin, vec3 between) {
	return exp((dot(skin.n, between) - 1.0) * skin.sharp) * skin.gleam;
}

vec3 her_light(Skin skin, vec3 way) {
	float far = dot(way, way);
	way *= inversesqrt(far);
	return HERS / (1.0 + far / 7000.0) * (skin.paint * 8.5 * max(dot(skin.n, way), 0.0) + glint(skin, normalize(way + vec3(0.0, 0.0, 1.0))));
}

vec3 in_light(Skin skin, vec3 at) {
	float edge = 1.0 - clamp(skin.n.z, 0.0, 1.0);
	edge *= edge * edge * max(0.35 - 0.65 * skin.n.x, -0.65 * skin.n.y);
	vec3 color = STARRY * (skin.paint * (0.5 + 2.0 * max(dot(skin.n, SKY), 0.0)) + edge * (0.10 + 1.7 * skin.gleam) + 1.4 * glint(skin, SKY_GLINT));
	vec3 way = vec3(eyes - at.xy, 110.0 - 0.5 * at.z);
	float far = dot(way, way);
	way *= inversesqrt(far);
	float faces = dot(skin.n, way);
	// where it ends the blood shines through
	float ends = (faces - 0.06) * 2.6;
	vec3 soft = skin.paint * (max(faces, 0.0) + skin.gleam * vec3(0.14, 0.044, 0.026) * max(1.0 - ends * ends, 0.0));
	color += HIS * his_light(at.xy) / (1.0 + far / 400000.0) * (soft * 2.6 + glint(skin, normalize(way + vec3(0.0, 0.0, 1.0))));
	if (lids > 0.0) {
		color += lids * her_light(skin, her - at);
		if (bounce > 0.0) {
			color += lids * bounce * HERS * skin.paint * max(dot(skin.n, HALL), 0.0);
		} else {
			color += lids * 0.7 * her_light(skin, her + OTHER - at);
		}
	}
	vec2 beside = (at.xy - eyes - vec2(0.0, 8.0)) / 100.0;
	float behind = max(1.0 - dot(beside, beside), 0.0);
	return NIGHT + color * skin.shade * (1.0 - near * behind * behind) + skin.glow;
}

// how far inside the stone that place is, below 0 it still lives
float stone_at(vec2 at, float grain) {
	return turned > 0.0 ? turned - distance(at, from) - grain * 30.0 : -1000.0;
}

// only before a bite its jaws are open that far
vec3 comes_near(Skin skin, float opened) {
	float edge = 1.0 - clamp(skin.n.z, 0.0, 1.0);
	edge *= edge * max(0.65 - 0.5 * (skin.n.x + skin.n.y), 0.15);
	return NEARER * (edge + 0.8 * skin.paint) * max(2.0 * opened - 1.0, 0.0);
}

// the cold of the night on what faces up, down is the y of its way out
vec3 rim(float down) {
	return STARRY * 0.9 * smoothstep(0.62, 0.92, -down);
}

Skin stony(Skin skin, vec3 stone) {
	float crack = 1.0 - stone.r;
	skin.paint = vec3(0.43, 0.42, 0.405) * (0.62 + 0.5 * stone.b) * (0.80 + 0.4 * stone.g) * (1.0 - 0.8 * crack);
	skin.n = normalize(skin.n + vec3(stone.g - 0.5, 0.5 - stone.g, 0.0) * 0.5);
	skin.shade = 0.12 + 0.88 * skin.shade;
	skin.gleam = 0.0;
	// it is pale in the dark too, and dust lies on what faces up
	skin.glow = STARRY * (0.6 * skin.shade * skin.paint) + rim(skin.n.y - 0.25 * (stone.g - 0.5));
	return skin;
}
