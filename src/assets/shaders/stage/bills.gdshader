shader_type canvas_item;
// a wall and what hangs on it, under a row of little lamps, `power` says which of them burn
#include "res://assets/shaders/lamp/lamp.gdshaderinc"

const int LAMPS = 26;

uniform float power[LAMPS];
// the first of them in the world, px it stands off the wall and px to the next
uniform vec2 first = vec2(0.0);
uniform float off = 22.0;
uniform float every = 72.0;
uniform float reach = 206.0;
uniform float bright = 1.9;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float row(vec3 normal) {
	float sum = 0.0;
	int here = int(floor((place.x - first.x) / every + 0.5));
	for (int i = max(here - 1, 0); i <= min(here + 1, LAMPS - 1); i++) {
		vec3 way = vec3(first.x + every * float(i) - place.x, first.y - place.y, off);
		float far = length(way);
		way /= far;
		float cone = smoothstep(0.1, 0.8, dot(-way, vec3(0.0, 0.94, -0.34)));
		float near = max(1.0 - far / reach, 0.0);
		sum += power[i] * cone * near * near * (0.3 + 0.7 * max(dot(normal, way), 0.0));
	}
	return sum * bright;
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	if (paint.a < 0.5) {
		discard;
	}
	vec3 normal = facing_viewer(texture(NORMAL_TEXTURE, UV).rg);
	float threshold = lamp_dither(floor(UV / TEXTURE_PIXEL_SIZE));
	float lit = floor(row(normal) * light_steps * 2.0 + threshold) / (light_steps * 2.0);
	COLOR = vec4(paint.rgb * COLOR.rgb * (lamplight(place, 0.0, normal, threshold) + lamp_color * lit), 1.0);
}
