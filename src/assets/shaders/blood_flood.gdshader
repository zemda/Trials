shader_type canvas_item;
/* a flood that fills a passage. It kills where its dark body begins, what stands before that is thin and lets the
   light through: a crest that hangs over, a foot that runs ahead, foam and drops */

#include "second/roofs/flood_surface.gdshaderinc"

/* px from where it starts: where a room begins, its roof, its floor, how high the foot stands there */
uniform vec4 rooms[5];
uniform vec2 home = vec2(0.0);
/* px the rectangle reaches past the front, and how far behind the front it kills */
uniform float ahead = 150.0;
uniform float kills = 6.0;
/* from its depth to its foam */
uniform vec4 tones[10] : source_color;
/* what it has torn along */
uniform sampler2D board : hint_default_transparent, filter_nearest;
uniform sampler2D hatch : hint_default_transparent, filter_nearest;
uniform sampler2D crate : hint_default_transparent, filter_nearest;
uniform sampler2D oar : hint_default_transparent, filter_nearest;
uniform sampler2D rag : hint_default_transparent, filter_nearest;
uniform vec3 stained : source_color = vec3(0.86, 0.36, 0.34);

const int DROPS = 24;
const float FALLS = 520.0;
/* px behind the line where nothing is made out any more */
const float DEEP = 320.0;

varying vec2 along;
varying vec2 place;

void vertex() {
	along = VERTEX;
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - home;
}

/* px past the line, up under the roof */
float crest(float y, vec4 room) {
	float high = room.z - room.y;
	return (10.0 + 0.12 * high) * pow(1.0 - clamp((y - room.y) / high, 0.0, 1.0), 2.0);
}

/* px past the line, down on the floor */
float foot(float y, vec4 room) {
	return (40.0 + room.w * 1.1 + 10.0 * sin(TIME * 2.3)) * (1.0 - pow(clamp((room.z - y) / room.w, 0.0, 1.0), 0.6));
}

/* where its back begins: it shoots up out of the shaft at the start, leaps and only then fills the passage */
float back(float x, float gone) {
	float top = min(rooms[0].y + 1.2 * max(gone - 50.0 - x, 0.0), rooms[0].z - 12.0);
	top = mix(top, rooms[0].y - 260.0, smoothstep(150.0, 340.0, gone));
	return top + 300.0 * (1.0 - smoothstep(0.0, 26.0, gone));
}

/* it wells up from behind and below: x across the way it goes, y along it */
vec2 wells(vec2 at, vec4 room) {
	float high = room.z - room.y;
	vec2 from = at - vec2(-1.3 * high - 60.0, room.z + 0.35 * high + 20.0);
	return vec2(atan(-from.y, from.x) * (6.5 + 0.045 * high), log(max(length(from), 40.0)) * (2.8 + 0.02 * high) - TIME * 2.4);
}

/* how high its skin stands towards us */
float skin(vec2 at, vec4 room, float inside) {
	vec2 p = wells(at, room);
	p += 0.9 * vec2(noise(p * 0.7 + 7.0), noise(p * 0.7 + vec2(3.0, 19.0)));
	float bent = 1.0 - clamp(inside / 16.0, 0.0, 1.0);
	return 30.0 * noise(p) + 12.0 * noise(p * vec2(2.3, 2.1) + 9.0) + 3.5 * noise(p * vec2(4.6, 4.4) + 5.0) + 14.0 * sqrt(1.0 - bent * bent);
}

float claw(vec2 at) {
	float ridge = 1.0 - abs(noise(at) * 2.0 - 1.0);
	return ridge * ridge;
}

vec4 carried(sampler2D what, vec2 size, vec2 off, float turn) {
	vec2 at = vec2(cos(turn) * off.x + sin(turn) * off.y, cos(turn) * off.y - sin(turn) * off.x) / size + 0.5;
	return at == clamp(at, 0.0, 1.0) ? textureLod(what, at, 0.0) : vec4(0.0);
}

/* it goes round with the water: ahead above, back below */
vec2 rolls(vec2 off, float speed, float round_) {
	float turn = TIME * speed + round_;
	return off - vec2(16.0, -9.0) * vec2(sin(turn), cos(turn));
}

/* above 0 in a drop, more towards its light side */
float drop(vec2 at, vec4 room, float n) {
	float turn = TIME * mix(1.3, 2.1, hash(vec2(n, 1.0))) + hash(vec2(n, 2.0));
	float seed = floor(turn) + n * 7.0;
	float s = fract(turn) * 0.62;
	float y = mix(room.y, room.z, hash(vec2(seed, 3.0)) * 0.9);
	vec2 speed = vec2(mix(60.0, 200.0, hash(vec2(seed, 4.0))), -mix(0.0, 170.0, hash(vec2(seed, 5.0))));
	vec2 off = at - vec2(max(crest(y, room), foot(y, room)), y) - speed * s - vec2(0.0, 0.5 * FALLS * s * s);
	vec2 way = normalize(speed + vec2(0.0, FALLS * s));
	vec2 lain = vec2(dot(off, way), dot(off, vec2(-way.y, way.x)));
	float big = hash(vec2(seed, 6.0));
	float r = mix(1.2, 5.0, big * big);
	float left = r - length(vec2(lain.x * (lain.x < 0.0 ? 0.42 : 0.9), lain.y));
	return left <= 0.0 ? -1.0 : 0.3 + 0.25 * dot(off, vec2(0.6, -0.8)) / r + 0.25 * left / r;
}

/* foam that comes off its edge in shreds */
float spray(vec2 at, float past) {
	vec2 p = at - TIME * vec2(46.0, 62.0);
	float fleck = 0.62 * noise(p * 0.42) + 0.5 * noise(p * vec2(0.05, 0.08) + 11.0) + 0.30 * exp(-past / 9.0) - 0.004 * past;
	return fleck > 0.86 ? 0.34 + 1.5 * (fleck - 0.86) : -1.0;
}

vec3 wreck(vec2 at, vec4 room) {
	float high = room.z - room.y;
	vec2 off = at - vec2(0.0, room.y);
	vec4 thing = carried(oar, vec2(116.0, 14.0), rolls(off - vec2(-46.0, high * 0.80), 0.9, 2.0), -0.5 + 0.3 * sin(TIME * 0.9));
	vec4 next = carried(crate, vec2(70.0, 60.0), rolls(off - vec2(-128.0, high * 0.58), 0.7, 4.0), TIME * 0.6);
	thing = next.a > 0.5 ? next : thing;
	next = carried(hatch, vec2(104.0, 54.0), rolls(off - vec2(-74.0, high * 0.38), 1.0, 1.0), 0.5 + 0.55 * sin(TIME * 1.1));
	thing = next.a > 0.5 ? next : thing;
	next = carried(rag, vec2(52.0, 71.0), rolls(off - vec2(-14.0, high * 0.60), 1.3, 3.0), 1.3 + 0.5 * sin(TIME * 1.7));
	thing = next.a > 0.5 ? vec4(next.rgb * 3.4, 1.0) : thing;
	next = carried(board, vec2(128.0, 34.0), rolls(off - vec2(-24.0, high * 0.16), 1.2, 0.0), -0.55 + 0.35 * sin(TIME * 1.2 + 1.0));
	thing = next.a > 0.5 ? next : thing;
	return thing.a > 0.5 ? mix(vec3(dot(thing.rgb, vec3(0.3, 0.6, 0.1))), thing.rgb, 0.3) * stained : vec3(0.0);
}

void fragment() {
	/* px past the line where it kills */
	float past = along.x - along.x / max(UV.x, 0.0001) + ahead + kills;
	float gone = place.x - past;
	vec2 at = floor(vec2(past, place.y)) + 0.5;
	/* one room for all of it, the one its front stands in, or it is cut where the next begins */
	vec4 room = rooms[0];
	for (int i = 1; i < 5; i++) {
		room = mix(room, rooms[i], smoothstep(-48.0, 48.0, gone - rooms[i].x));
	}
	float tone = 0.05;
	vec3 stuff = vec3(0.0);
	if (at.x > -DEEP || gone < 340.0) {
		/* what is thrown ahead sinks */
		float over = max(at.x, 0.0);
		vec2 thrown = at - vec2(0.0, 0.26 * over + 0.0045 * over * over);
		float high_up = clamp((room.z - thrown.y) / (room.z - room.y), 0.0, 1.0);
		vec2 flow = wells(thrown, room);
		float fine = noise(flow * vec2(8.0, 20.0));
		float lobes = claw(vec2(flow.x * 0.55, TIME * 0.6));
		float claws = lobes * (0.7 + 0.6 * claw(vec2(flow.x * 1.7 + 9.0, TIME * 1.3)));
		float laps = 6.0 * noise(vec2(at.x * 0.05 - TIME * 2.6, 3.0));
		float inside = max(crest(thrown.y, room) + (8.0 + 40.0 * high_up * high_up * high_up) * claws, foot(at.y + laps, room)) + 3.0 * fine - at.x;
		vec2 falls = vec2(-1.5, 0.0);
		float sunk = at.y - back(at.x + gone, gone) + 8.0 * (fine - 0.5) - 10.0 * lobes;
		if (sunk < inside) {
			inside = sunk;
			falls = vec2(0.0, 1.5);
		}
		tone = -1.0;
		if (inside > 0.0) {
			float far = smoothstep(-DEEP, -0.3 * DEEP, at.x);
			float here = skin(thrown, room, inside);
			vec3 n = normalize(vec3(here - skin(thrown + vec2(1.5, 0.0), room, inside + falls.x), here - skin(thrown + vec2(0.0, 1.5), room, inside + falls.y), 1.5));
			float front = exp(min(at.x, 0.0) / 70.0);
			float heavy = 0.55 + 0.8 * noise(flow * vec2(0.35, 0.5) + 60.0);
			float form = max(dot(n, vec3(0.30, -0.78, 0.55)), 0.0) * heavy;
			float gloss = pow(max(dot(n, normalize(vec3(0.30, -0.70, 1.0))), 0.0), 30.0) * heavy;
			float through = smoothstep(-6.0, 14.0, at.x + 6.0 * (fine - 0.5));
			tone = 0.05 + far * ((0.13 + 0.24 * front) * form + (0.12 + 0.40 * front) * gloss * (0.5 + 0.5 * fine)) + 0.26 * through;
			/* it foams where it breaks, at the crest and at the foot */
			float breaks = abs(2.0 * high_up - 1.0);
			float some = noise(vec2(flow.x * 1.2 + 40.0, flow.y * 1.6)) + 0.35 * exp(-inside / 18.0) * lobes * breaks;
			tone += far * smoothstep(0.62, 0.95, some) * (0.08 + 0.40 * front) * (0.25 + 0.75 * breaks) * smoothstep(0.35, 0.80, fine) * (0.3 + form);
			/* what runs over it hides it */
			if (noise(flow * vec2(1.3, 1.1) + 20.0) < 0.66) {
				stuff = wreck(at, room) * far * (0.35 + 0.9 * form + 0.5 * gloss);
			}
		}
		if (at.x > 0.0) {
			tone = inside > 0.0 ? tone : spray(at, -inside);
			for (int i = 0; i < DROPS; i++) {
				tone = max(tone, drop(at, room, float(i)));
			}
		}
	}
	COLOR = tones[int(clamp(floor(tone * 10.0 + bayer(at) - 0.5), 0.0, 9.0))];
	if (stuff.r > 0.0) {
		COLOR.rgb = stuff;
	}
	if (tone < 0.0) {
		COLOR.a = 0.0;
	}
}
