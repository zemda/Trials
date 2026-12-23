shader_type canvas_item;
render_mode unshaded;

#include "res://assets/shaders/loom/loom.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform vec2 extent = vec2(640.0, 368.0);
// px of bare warp over the picture
uniform float head = 80.0;
uniform vec3 warp : source_color = vec3(0.80, 0.70, 0.60);
// what is brighter is sewn on, in stitches of so many px
uniform float sewn = 0.76;
uniform float stitch = 2.0;
// the tint of the yarn that is drawn as yarn already and only laid into the cloth
uniform vec3 spun = vec3(1.0, 0.980, 0.929);
// yarn no light falls on and none is missing on, and how bright it is
uniform vec3 trace = vec3(-1.0);
uniform float trace_light = 0.8;
// where he pulls at it and how much, radius in w
uniform vec4 dent = vec4(0.0, 0.0, 0.0, 60.0);
// where he is, 0 in z when he is not in the cloth
uniform vec3 him = vec3(0.0);
// rings: place, age in seconds, strength
uniform vec4 rings[4];
uniform int ringing = 0;
uniform float jolt = 0.0;

const vec2 TO_LIGHT = vec2(-0.66, -0.75);

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

// slope of the cloth, tied to the posts and the beam
vec2 slope(vec2 p) {
	vec2 from = p - dent.xy;
	vec2 sum = -2.0 * from / dent.w * dent.z * exp(-dot(from, from) / (dent.w * dent.w));
	for (int i = 0; i < ringing; i++) {
		vec4 ring = rings[i];
		vec2 off = p - ring.xy;
		float away = length(off) + 0.01;
		float at = away - ring.z * 330.0;
		if (abs(at) < 120.0) {
			sum += off / away * ring.w * exp(-ring.z * 3.4) * cos(at * 0.11) * exp(-at * at / 1700.0);
		}
	}
	sum += vec2(0.10 * cos(p.x * 0.021 + TIME * 0.9 + p.y * 0.006), 0.06 * cos(p.y * 0.027 - TIME * 0.7));
	vec2 edge = min(p + vec2(0.0, head), extent - p);
	return sum * smoothstep(0.0, 26.0, edge.x) * smoothstep(0.0, 14.0, edge.y);
}

// how a heavy web turns to and from the light
float drape(vec2 p) {
	float down = p.y * 0.0062;
	return 0.62 * cos(p.x * 0.0196 + 1.2 * sin(down + 0.4) + 0.5) + 0.40 * cos(p.x * 0.0437 - 1.7 * sin(down * 1.6 + 1.1) + 2.2)
		+ 0.24 * cos(p.x * 0.0911 + 2.3 * sin(down * 0.9) + p.y * 0.012);
}

// a broad fall of light from the upper left
float sun(vec2 p) {
	float across = p.x * 0.762 - p.y * 0.648;
	float near = abs(across - 128.0 - 14.0 * sin(TIME * 0.17)) / 120.0;
	float far = abs(across - 372.0) / 52.0;
	float wide = exp(-near * near * near) + 0.45 * exp(-far * far * far);
	return wide * (0.86 + 0.14 * sin(across * 0.48));
}

vec3 seen(vec2 p, vec2 at, vec2 per_pixel, vec2 pixel, vec2 uv) {
	return texture(screen, uv + (p - at) / per_pixel * pixel).rgb;
}

void vertex() {
	place = VERTEX - vec2(0.0, head);
}

void fragment() {
	vec2 per_pixel = vec2(dFdx(place.x), abs(dFdy(place.y)));
	vec2 tilt = slope(place);
	vec2 q = place - tilt * 3.0 - vec2(0.0, jolt);
	vec2 s = floor(q / stitch);
	vec2 t = q / stitch - s;
	vec3 best = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 o = (vec2(float(i & 1), float(i >> 1)) - 0.5) * 0.5;
		vec3 other = seen((s + 0.5 + o) * stitch, place, per_pixel, SCREEN_PIXEL_SIZE, SCREEN_UV);
		best = luma(other) > luma(best) ? other : best;
	}
	vec2 c = floor(q / cell) - vec2(0.0, floor(wound));
	vec2 f = fract(q / cell);
	float left = laid(c);
	float beam = sun(place);
	float bend = max(1.0 + dot(tilt, TO_LIGHT) * 0.9, 0.5);
	vec2 away = (place - him.xy) * vec2(1.0, 0.85);
	float near = him.z * exp(-dot(away, away) / 1500.0);
	vec3 color;
	if (luma(best) > sewn && distance(best / best.r, spun) < 0.012) {
		color = seen(q, place, per_pixel, SCREEN_PIXEL_SIZE, SCREEN_UV);
	} else if (luma(best) > sewn) {
		// one slanted stitch of thick yarn
		float off = abs(t.x + t.y - 1.0);
		color = best * mix(0.36, 1.06 - 0.45 * off * off, 1.0 - smoothstep(0.46, 0.74, off));
	} else {
		// what is sewn on lies higher and throws a shadow
		float high = luma(seen(q - vec2(2.4, 2.8), place, per_pixel, SCREEN_PIXEL_SIZE, SCREEN_UV));
		// the furrows of the yarn throw one too
		high = max(high, luma(seen(q - vec2(1.2, 1.6), place, per_pixel, SCREEN_PIXEL_SIZE, SCREEN_UV)));
		float shadow = high > sewn ? 0.42 : 1.0;
		if (left >= 0.0) {
			vec2 row = row_of(c);
			// weft over weft, every row a stitch aside
			float bead = 2.0 * fract((q.x / cell + mod(c.y, 2.0)) * 0.5) - 1.0;
			float round = 2.0 * f.y - 1.0;
			float yarn = (1.10 - 0.42 * bead * bead) * (1.03 - 0.55 * round * round) * (0.90 + 0.20 * hash(c.y)) * (0.95 + 0.10 * hash(c.x + 311.0));
			yarn *= 1.0 + 0.09 * sin(c.x * 0.13 + hash(c.y) * 40.0);
			float hangs = pow(clamp(0.66 - 0.33 * drape(place), 0.24, 1.3), 1.35) * 1.5;
			float light = hangs * (0.62 + 0.85 * beam) * mix(1.12, 0.92, smoothstep(120.0, 640.0, place.x + place.y * 0.5));
			light *= row.x < 0.0 ? 1.0 : mix(0.42, 1.0, smoothstep(1.0, 13.0, strip - row.y));
			float fresh = exp(-left * 0.045);
			// what walks behind it is woven into it, linen catches the light everywhere
			vec3 dyed = seen((floor(q / cell) + 0.5) * cell, place, per_pixel, SCREEN_PIXEL_SIZE, SCREEN_UV);
			light = mix(light, max(light, 0.95), smoothstep(0.58, 0.70, luma(dyed)));
			if (distance(dyed, trace) < 0.02) {
				light = trace_light;
				fresh = 0.0;
			}
			color = (dyed * 1.12 + vec3(0.020, 0.016, 0.025)) * yarn * light * bend * (1.0 + 0.8 * fresh) + vec3(0.09, 0.075, 0.07) * fresh * yarn;
			color *= 1.0 - 0.5 * near;
		} else {
			color = min(seen(q, place, per_pixel, SCREEN_PIXEL_SIZE, SCREEN_UV), vec3(sewn)) * 0.92;
			float strand = floor(q.x / 4.0);
			float off = abs(q.x / 4.0 - strand - 0.5) * 4.0;
			float thin = smoothstep(18.0, 105.0, length(away)) * him.z + 1.0 - him.z;
			float cover = (1.0 - smoothstep(0.2, 0.62, off)) * (0.10 + 0.62 * beam) * (0.45 + 0.75 * hash(strand)) * mix(0.10, 1.0, thin);
			// nothing holds where the hem is torn out
			cover *= row_of(c).x < 0.0 ? 0.0 : 1.0;
			color = mix(color * (1.0 - 0.45 * near), warp * bend, cover);
		}
		color *= shadow;
	}
	COLOR = vec4(color, 1.0);
}
