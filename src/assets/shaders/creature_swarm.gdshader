shader_type canvas_item;
render_mode unshaded;
/* a whole swarm is one mesh, here every body goes to its place and moves its wings. green says which body it is,
   red what kind, alpha below 1 is its eye. what comes out is data for creature_skin.gdshader */

/* SwarmSheet.Kind */
const int CLUMPS = 1;
const int PALE = 2;
const int FLOCKS = 8;
/* where in a row of the sheet: 4 from above, wings flat to shut, 5 from the front, wings up to down, 2 that sit, 4 clumps, 4 of three in line */
const float ABOVE = 0.0;
const float FRONT = 4.0;
const float SITS = 9.0;
const float CLUMP = 11.0;
const float THREE = 15.0;
/* round the core it kills (px) */
const float KILLS = 20.0;
/* what those are made of that catch no light, and the wings of the others */
const float FLESH = 60.0;
const float WING = 114.0;
/* at home the dark ones stay back, he sees the others one by one */
const float BACK = 58.5;
/* where the moon stands */
const vec2 MOON = vec2(-0.5, -0.866);
/* so far from the middle of the mass (px) the dark ones have a dark line round them, further out their light edge stays */
const float INNER = 16.0;

uniform vec2 was[64];
uniform vec2 at[64];
uniform vec2 up[64];
/* share of the way from the last tick to this one */
uniform float between = 1.0;
/* the mass, how far it went in the tick, how far it is closed (px) and where it turns to */
uniform vec2 middle;
uniform vec2 moved;
uniform float closed = 0.0;
uniform vec2 head = vec2(1.0, 0.0);
uniform vec2 core;
/* pictures of the wings, a beat has eight */
uniform float beat = 0.0;
/* how far light has run over the mass */
uniform float ran = 0.0;
/* from one picture to the next, share of the sheet */
uniform float stride = 0.1;

/* 1 catches no light, 2 is what fills the mass and has no drawing at all */
varying flat float dark;
varying flat float eye;
varying flat float tone;
varying flat float blue;
varying flat float lined;
varying flat float home;

void vertex() {
	int kind = int(COLOR.r * 255.0 + 0.5);
	int body = int(COLOR.g * 255.0 + 0.5);
	blue = COLOR.b;
	eye = COLOR.a < 0.9 ? 1.0 : 0.0;
	float own = fract(float(body) * 0.618);
	vec2 moves = at[body] - was[body];
	vec2 place = mix(was[body], at[body], between);
	vec2 off = place - middle + moved * (1.0 - between);
	bool inside = length(off) < closed;
	home = closed < 14.0 ? 1.0 : 0.0;
	bool fills = inside && (kind & CLUMPS) > 0;
	bool fast = length(moves) > 0.7 + own * 0.6;
	float wing = 0.0;
	/* how much of the sky the wings lie open to */
	float open = 0.5;
	float turn = 0.0;
	vec2 face = vec2(0.0);

	/* each beats at its own pace and holds its wings open now and then */
	float clock = beat * (0.8 + 0.5 * own) + own * 97.0;
	float stroke = abs(mod(clock, 8.0) - 4.0);
	bool holds = moves.y > 1.1 || mod(clock, 32.0 + 40.0 * own) < 9.0;
	if (dot(up[body], up[body]) > 0.1) {
		turn = atan(up[body].x, -up[body].y);
		VERTEX.x *= own > 0.5 ? -1.0 : 1.0;
		wing = SITS + step(1.5, length(up[body]));
		open = (wing - SITS) * 0.8;
		eye *= 2.0;
	} else if (fills) {
		turn = atan(moves.y, moves.x);
		wing = CLUMP + 2.0 * float(body & 1) + step(4.0, mod(clock, 8.0));
	} else if ((kind & FLOCKS) > 0 && fast && home < 0.5 && dot(off, head) < 6.0) {
		turn = atan(moves.y, moves.x);
		wing = THREE + 2.0 * float(body & 1) + step(4.0, mod(clock, 8.0));
	} else if (fast) {
		turn = atan(moves.y, moves.x);
		wing = holds ? 0.0 : min(floor(stroke), 3.0);
		open = 1.0 - wing / 3.0;
		wing += ABOVE;
		face = vec2(UV.x * 0.36, 0.0);
	} else {
		turn = clamp(moves.x * 0.4, -0.5, 0.5);
		wing = holds ? 1.0 : floor(stroke + 0.5);
		open = 1.0 - abs(wing - 1.5) * 0.4;
		wing += FRONT;
		place.y += (stroke - 2.0) * 0.6;
		face = vec2(0.0, -UV.x * 0.2);
	}

	/* in the mass only those catch the light that fly his way when it runs over them, the others are dark like what fills it */
	float band = sin(dot(off, head) * 0.14 - ran + own * 1.4);
	bool shows = (kind & PALE) > 0 && (!inside || (dot(moves - moved, head) > -0.5 && band > -0.7));
	dark = shows ? 0.0 : fills ? 2.0 : 1.0;
	lined = !fills && length(off) < (shows ? closed : min(closed, INNER)) ? 1.0 : 0.0;
	if (inside) {
		tone = shows ? band * 0.7 + 0.1 : fills ? 0.1 : 0.75;
	} else {
		tone = shows ? mix(-1.9, 0.6, open) + 0.35 * dot(normalize(off + 0.01), MOON) - 0.6 * (1.0 - home) : -0.2;
	}

	mat2 way = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	if (eye > 0.5) {
		VERTEX = round(place + way * face) + (eye < 1.5 && distance(place, core) < KILLS ? VERTEX : vec2(0.0));
	} else {
		UV.x += stride * wing;
		VERTEX = place + way * VERTEX;
	}
}

void fragment() {
	vec4 cell = texture(TEXTURE, UV);
	float there = step(0.75, cell.a);
	if (eye > 0.5) {
		COLOR = vec4(240.0 / 255.0, 0.5, blue, 1.0);
	} else {
		float stuff = there * dark > 0.5 ? (home > 0.5 ? BACK : FLESH) / 255.0 : cell.r > 0.3 && cell.r < 0.5 ? WING / 255.0 : cell.r;
		float drawn = dark > 1.5 ? 128.0 / 255.0 : cell.g;
		float lit = there * max(step(0.3, cell.r), step(0.5, dark)) * tone * 40.0 / 255.0;
		COLOR = vec4(stuff, drawn + lit, blue, max(there, lined * step(0.25, cell.a)));
	}
}
