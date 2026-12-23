// what a row of lamps sends through the gaps of the boards below it, the boards lie at 0 and run away from the viewer
#include "res://assets/shaders/lamp/lamp.gdshaderinc"

const int LAMPS = 26;
// half of him and how high he is
const vec2 HIM = vec2(6.0, 30.0);

uniform float power[LAMPS];
// the first of the row, px to the next and how far one reaches over the boards
uniform vec2 first = vec2(796.0, -178.0);
uniform float every = 72.0;
uniform float spread = 46.0;
// a lamp by itself before the row and one behind it, how far they reach is their z
uniform vec3 alone = vec3(440.0, -87.0, 170.0);
uniform vec3 behind = vec3(2752.0, -106.0, 90.0);
uniform float alone_power = 1.0;
uniform float behind_power = 0.4;
// how wide it burns by itself and in the row, a wide one throws soft light
uniform vec2 bulbs = vec2(8.0, 20.0);
uniform float board = 16.0;
uniform float gap = 0.8;
// his feet
uniform vec2 stands = vec2(-1e5, 0.0);
// where the cellar begins
uniform vec2 corner = vec2(16.0, 5.0);
// px below the boards at which a third of the light is left
uniform float sinks = 130.0;
uniform float ray_gain = 1.6;
uniform float glow_gain = 0.5;

varying vec2 place;
varying flat vec2 eye;
varying flat vec4 tint;

// a point of the picture on the plane that seems `scale` as large as the front
vec2 on_plane(vec2 at, float scale) {
	return eye + (at - eye) / scale;
}

// some boards lie close, some have shrunk
float gap_luck(float through) {
	float number = through / board;
	float low = floor(number);
	float luck = mix(fract(sin(low * 12.9898) * 43758.5453), fract(sin((low + 1.0) * 12.9898) * 43758.5453), smoothstep(0.35, 0.65, number - low));
	return 0.12 + 1.9 * luck * luck;
}

float past_him(float through, vec2 lamp_at) {
	float feet = mix(through, lamp_at.x, stands.y / lamp_at.y);
	float head = mix(through, lamp_at.x, (stands.y - HIM.y) / lamp_at.y);
	float over = min(max(feet, head) - stands.x, stands.x - min(feet, head)) + HIM.x;
	return 1.0 - smoothstep(-1.5, 1.5, over);
}

float open_until(float x, float wide) {
	float number = floor(x / board + 0.5);
	return 2.0 * wide * number + clamp(x - number * board, -wide, wide);
}

// light between two points one behind the other, x are the rays through the gaps, y the glow around them
vec2 through_boards(vec2 near, vec2 far, vec2 lamp_at, float reach, float bulb) {
	vec2 grown = 1.0 - vec2(near.y, far.y) / lamp_at.y;
	vec2 through = lamp_at.x + (vec2(near.x, far.x) - lamp_at.x) / grown;
	float middle = 0.5 * (through.x + through.y);
	float soft = (0.5 - 0.5 * bulb * near.y / lamp_at.y) / grown.x;
	float half_way = max(0.5 * abs(through.y - through.x), soft);
	float ray = (open_until(middle + half_way, gap) - open_until(middle - half_way, gap)) / (2.0 * half_way);
	float aside = (middle - lamp_at.x) / reach;
	return vec2(ray * gap_luck(middle) * past_him(middle, lamp_at), 1.0) * exp(-aside * aside - near.y / sinks) / grown.x;
}

float facing(vec2 at, vec2 lamp_at, vec3 normal, float turned) {
	return mix(1.0, max(dot(normal, normalize(vec3(lamp_at - at, 60.0))), 0.0), turned);
}

// `turned` is how much it matters where a surface looks, the air looks nowhere
float under_lamps(vec2 near, vec2 far, vec3 normal, float turned) {
	vec2 both = vec2(ray_gain, glow_gain);
	float sum = 0.0;
	bool before = near.x < 0.5 * (alone.x + behind.x);
	vec3 single = before ? alone : behind;
	if (abs(near.x - single.x) < 2.4 * single.z * (1.0 - near.y / single.y)) {
		sum = (before ? alone_power : behind_power) * dot(through_boards(near, far, single.xy, single.z, bulbs.x), both) * facing(near, single.xy, normal, turned);
	}
	int here = int(floor((near.x - first.x) / every + 0.5));
	for (int i = max(here - 1, 0); i <= min(here + 1, LAMPS - 1); i++) {
		if (power[i] > 0.0) {
			vec2 lamp_at = vec2(first.x + every * float(i), first.y);
			sum += power[i] * dot(through_boards(near, far, lamp_at, spread, bulbs.y), both) * facing(near, lamp_at, normal, turned);
		}
	}
	return sum;
}

// on top of the boards, `deep` px behind the middle of the floor
float on_boards(float along, float deep) {
	bool before = along < 0.5 * (alone.x + behind.x);
	vec3 single = before ? alone : behind;
	vec3 away = vec3(along - single.x, single.y, deep);
	float shade = mix(past_him(along, single.xy), 1.0, 0.25 + 0.75 * smoothstep(2.0, 9.0, deep));
	float sum = (before ? alone_power : behind_power) * pow(single.y * single.y / dot(away, away), 1.5) * shade;
	int here = int(floor((along - first.x) / every + 0.5));
	for (int i = max(here - 1, 0); i <= min(here + 1, LAMPS - 1); i++) {
		float aside = (along - first.x - every * float(i)) / spread;
		sum += 0.4 * power[i] * exp(-aside * aside);
	}
	return sum;
}
