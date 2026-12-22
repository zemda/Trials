shader_type canvas_item;
/* the parts of a creature are data: red says what a cell is made of, green how light it is,
   blue is the number of the body times 32 and the order of the part in it. here they get the light and the edge of the map.
   red is 60 for flesh, down to 58 it hides in the dark, 68 for flesh with a light of its own, 88 for what glows, 100 for bone, 114 for wings that catch the moon, 130 for rope and crumbs,
   144 to 159 for broken ground, 170 for water, 180 for glass, 224 for what is dark, 240 for mint. half of it is far away or dead,
   68, 88 and 100 burn at 64, 83 and 94 */

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec3 light = vec3(0.45, 0.45, 0.45);
uniform vec3 shade = vec3(0.09, 0.09, 0.09);
uniform vec3 edge = vec3(1.0, 1.0, 1.0);
/* the light creatures carry in this map, what is pale on them leans to it and so away from the edge of the map */
uniform vec3 life = vec3(1.0, 1.0, 1.0);
/* what the dusk of the map takes, given back to the mint and most of it to wings */
uniform vec3 dusk = vec3(1.0, 1.0, 1.0);
/* the ground of the map, for what is made of it */
uniform sampler2D fill : repeat_enable, filter_nearest, hint_default_black;
uniform vec3 fill_tint = vec3(1.0, 1.0, 1.0);

const vec3 MINT = vec3(0.361, 0.949, 0.69);
const vec3 DANGER = vec3(1.0, 0.25, 0.15);
/* what is left of the light on flesh that hides */
const float HIDDEN = 0.35;

/* where the world lies on the screen and how large */
varying flat vec4 view;

void vertex() {
	view = vec4(CANVAS_MATRIX[3].xy, CANVAS_MATRIX[0][0], CANVAS_MATRIX[1][1]);
}

/* never as dark as the night behind it: steps of lightness 5, 18, 29, 39 in every map */
vec3 hide(int level) {
	if (level <= 0) { return shade * 0.4 + light * 0.12; }
	if (level == 1) { return shade * 0.3 + light * 0.38; }
	if (level == 2) { return shade * 0.2 + light * 0.62; }
	return light * (level == 3 ? 0.88 : 1.25);
}

vec3 pale_as(vec3 hue, int level) {
	if (level <= 0) { return hue * 0.12 + shade * 0.3; }
	if (level == 1) { return hue * 0.36 + light * 0.1; }
	if (level == 2) { return hue * 0.62 + 0.08; }
	if (level == 3) { return hue * 0.5 + 0.46; }
	return vec3(0.995);
}

vec3 bone(int level) {
	return pale_as(mix(edge, life, 0.4), level);
}

vec3 wing(int level) {
	return min(pale_as(mix(edge, life, 0.75), level) * mix(vec3(1.0), dusk, 0.8), 1.0);
}

/* white where it is brightest */
vec3 glow(int level) {
	return level > 3 ? mix(life, vec3(1.0), 0.75) : life * (0.55 + 0.15 * float(level));
}

/* 3 for its bright surface */
vec3 water(float tone) {
	vec3 hue = mix(edge, life, 0.6);
	vec3 deep = hue * 0.48 + light * 0.25;
	return tone > 0.0 ? mix(deep, hue, tone / 3.0) : deep * (1.0 + 0.25 * tone);
}

/* flesh with a light of its own is lighter than the others and half as deep in the colour of the map */
vec3 pale(vec3 flesh) {
	return mix(flesh, vec3(dot(flesh, vec3(0.3, 0.59, 0.11))), 0.55) * 1.2;
}

/* a piece broken out of the ground of the map */
vec3 stone(ivec2 at) {
	vec3 rock = texelFetch(fill, (at + ivec2(5, 3)) % textureSize(fill, 0), 0).rgb * fill_tint;
	return at.y < 1 ? edge * 0.3 + rock * 0.4 : rock * 0.7 + shade * 0.2;
}

void fragment() {
	vec2 world = (FRAGCOORD.xy - view.xy) / view.zw;
	vec2 at = FRAGCOORD.xy + (floor(world) + 0.54 - world) * view.zw;
	/* only at the middle of a pixel of the screen, in the browser it is smoothed in between */
	#define NEAR(x, y) textureLod(screen_texture, (floor(at + vec2(x, y) * view.zw) + 0.5) * SCREEN_PIXEL_SIZE, 0.0)
	#define BODY(c) floor(c.b * 255.0 / 32.0 + 0.004)
	/* crumbs have no dark line */
	#define LINED(c) (c.a > 0.5 && c.b < 0.99)
	/* glass and all that is seen through it */
	#define GLAZED(c) (c.a > 0.5 && c.r > 0.64 && BODY(c) == BODY(here))
	vec4 here = NEAR(0.0, 0.0);
	vec4 right = NEAR(1.0, 0.0);
	vec4 left = NEAR(-1.0, 0.0);
	vec4 down = NEAR(0.0, 1.0);
	vec4 up = NEAR(0.0, -1.0);
	vec4 paint = vec4(0.0);
	if (here.a < 0.5) {
		if (LINED(right) || LINED(left) || LINED(down) || LINED(up)) {
			paint = vec4(shade * 0.12, 0.9);
		}
	} else {
		int stuff = int(here.r * 255.0 + 0.5);
		float tone = (here.g * 255.0 - 128.0) / 40.0;
		vec4 lit = NEAR(-1.0, -1.0);
		bool far = stuff < 55;
		int whole = far ? stuff * 2 : stuff;
		bool burns = (whole > 61 && whole < 65) || (whole > 81 && whole < 85) || (whole > 91 && whole < 96);
		if (stuff < 40 || (stuff > 54 && stuff < 80)) {
			bool shines = burns || (whole > 65 && whole < 72);
			float v = 0.75 + tone - (far ? 1.0 : 0.0) + (shines ? 1.0 : 0.0);
			v += 0.55 * (1.0 - step(0.5, NEAR(-7.0, -10.0).a)) + 0.55 * (1.0 - step(0.5, NEAR(-4.0, -6.0).a))
					+ 0.6 * (1.0 - step(0.5, NEAR(-2.0, -3.0).a)) - 0.9 * (1.0 - step(0.5, NEAR(1.0, 3.0).a));
			paint = vec4(hide(clamp(int(floor(v + 0.5)), 0, shines ? 4 : 3)), 1.0);
			if ((lit.a > 0.5 && lit.b < here.b - 0.002) || (up.a > 0.5 && up.b < here.b - 0.002)) {
				paint.rgb = hide(3);
			}
			if (shines) {
				paint.rgb = pale(paint.rgb);
			}
			bool other = lit.a > 0.5 && BODY(lit) < BODY(here);
			if (min(min(right.a, left.a), min(down.a, up.a)) < 0.5 || other) {
				paint.rgb = (shines ? mix(bone(2), bone(3), 0.5) : light * 0.62 + edge * 0.18) * (far ? 0.75 : 1.0);
			}
			if ((lit.a < 0.5 || other) && !far) {
				bool covered = other || NEAR(-4.0, -4.0).a + NEAR(-6.0, -6.0).a + NEAR(-9.0, -9.0).a + NEAR(-13.0, -13.0).a > 0.5;
				if (!covered) {
					paint.rgb = shines ? bone(3) : clamp(light * 0.5 + edge * 0.6, 0.0, 1.0);
				}
			}
			paint.rgb *= mix(HIDDEN, 1.0, clamp(far ? float(stuff - 29) : float(stuff - 58) * 0.5, 0.0, 1.0));
		} else if (stuff < 120) {
			vec4 low = NEAR(1.0, 1.0);
			float v = 3.0 + tone - (far ? 1.0 : 0.0);
			v += abs(lit.b - here.b) + abs(lit.r - here.r) > 0.003 ? 1.0 : 0.0;
			v -= abs(low.b - here.b) + abs(low.r - here.r) > 0.003 ? 1.0 : 0.0;
			v -= abs(down.b - here.b) + abs(down.r - here.r) > 0.003 ? 0.7 : 0.0;
			int level = clamp(int(floor(v + 0.5)), 0, 4);
			paint = vec4(stuff > 110 ? wing(level) : stuff > 85 && stuff < 90 ? glow(level) : bone(level), 1.0);
		} else if (stuff > 119 && stuff < 140) {
			paint = vec4((edge * 0.42 + light * 0.25) * (1.0 + 0.25 * tone), 1.0);
		} else if (stuff > 143 && stuff < 160) {
			int column = int(here.g * 255.0 + 0.5);
			paint = vec4(column > 127 ? edge : stone(ivec2(column, stuff - 144)), 1.0);
		} else if (stuff > 164 && stuff < 190) {
			paint = stuff < 175 ? vec4(water(tone), 1.0) : vec4(shade * 0.3 + light * (0.7 + 0.3 * tone), 0.86);
			if (LINED(here)) {
				if (!GLAZED(up) || !GLAZED(left)) {
					paint = vec4(bone(3), 1.0);
				} else if (!GLAZED(down) || !GLAZED(right)) {
					paint = vec4(bone(2), 1.0);
				} else if (!GLAZED(NEAR(-2.0, -1.0)) || !GLAZED(NEAR(-1.0, -2.0))) {
					paint = vec4(mix(paint.rgb, edge, 0.4), 1.0);
				}
			}
		} else if (stuff < 230) {
			paint = vec4(shade * 0.08, 1.0);
		} else {
			paint = vec4(MINT * dusk, 1.0);
		}
		if (burns) {
			paint.rgb = mix(DANGER * 0.5, DANGER + 0.15, max(paint.r, max(paint.g, paint.b))) * dusk;
		}
		float most = max(max(LINED(right) ? BODY(right) : 0.0, LINED(left) ? BODY(left) : 0.0), max(LINED(down) ? BODY(down) : 0.0, LINED(up) ? BODY(up) : 0.0));
		if (most > BODY(here)) {
			paint = vec4(shade * 0.12, 1.0);
		}
	}
	/* the tint of a ghost comes in with it */
	COLOR *= paint;
}
