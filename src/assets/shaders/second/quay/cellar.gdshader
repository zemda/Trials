shader_type canvas_item;

#include "res://assets/shaders/depth/depth_view.gdshaderinc"

// a room behind an opening in the stone. the ring's alpha is 1 on its stones, 0.5 where the room shows, its colour there is the shade
const float RING = 9.0;
// px from the floor over it to the ring
const float ABOVE = 24.0;
const vec2 MORE = vec2(30.0, 8.0);
const float TONES = 6.0;

uniform sampler2D wall : filter_nearest, repeat_disable;
uniform float wall_scale = 0.93;
uniform float clock = 0.0;
// in px of the opening: the flame, or what its cord hangs from
uniform vec2 lamp = vec2(112.0, 40.0);
uniform vec2 reach = vec2(74.0, 60.0);
uniform vec3 warm = vec3(0.102, 0.059, 0.008);
uniform float flicker = 0.12;
// a lamp on a cord hangs in the opening, others stand at the wall
uniform float cord = 0.0;
uniform float swing = 0.0;
uniform float swing_time = 2.6;
// px of the opening from which there is water
uniform float water = 1000.0;

varying flat vec2 shift;
varying flat vec4 tint;

float bayer(vec2 at) {
	vec2 two = mod(at, 2.0);
	vec2 four = floor(mod(at, 4.0) * 0.5);
	float fine = two.x * 2.0 + two.y * 3.0 - 4.0 * two.x * two.y;
	float coarse = four.x * 2.0 + four.y * 3.0 - 4.0 * four.x * four.y;
	return (fine * 4.0 + coarse) / 16.0;
}

void vertex() {
	tint = COLOR;
	vec2 view = (view_to_world(SCREEN_MATRIX, CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 middle = (MODEL_MATRIX * vec4(0.5 / TEXTURE_PIXEL_SIZE.x, -ABOVE, 0.0, 1.0)).xy;
	shift = clamp((view - middle) * (1.0 - wall_scale), -MORE, MORE);
}

void fragment() {
	vec4 ring = texture(TEXTURE, UV);
	vec2 at = UV / TEXTURE_PIXEL_SIZE - RING;
	if (ring.a > 0.2 && ring.a < 0.8) {
		vec2 px = floor(at);
		float under = step(water, px.y);
		vec2 seen = at - shift;
		float wave = sin(px.y * 1.1 - clock * 2.3 + sin(px.x * 0.05 + clock) * 1.4);
		seen = mix(seen, vec2(seen.x + wave * (px.y - water) * 0.22, 2.0 * water - seen.y), under);
		vec3 room = texture(wall, (floor(seen) + 0.5 + MORE) / vec2(textureSize(wall, 0))).rgb;
		float turn = swing * sin(TAU * clock / swing_time);
		vec2 from = mix(floor(seen), vec2(px.x, mix(px.y, 2.0 * water - px.y, under)), step(0.5, cord));
		vec2 flame = lamp + cord * vec2(sin(turn), cos(turn));
		float burns = 1.0 + flicker * (0.5 * sin(clock * 7.3) + 0.3 * sin(clock * 12.7 + 1.0) + 0.2 * sin(clock * 3.1));
		float light = clamp(1.08 - length((from - flame) / (reach * burns)), 0.0, 1.0);
		light = floor(light * TONES + bayer(px) * 0.8) / TONES;
		float shade = ring.r * (1.0 - 0.5 * light) + 0.5 * light;
		room = (room * (1.0 + 1.5 * light) + light * warm) * shade;
		float glint = step(0.93, sin(px.x * 0.21 + wave * 1.7) * cos(px.y * 1.9 - clock * 1.3)) * (0.25 + light);
		ring = vec4(mix(room, room * vec3(0.5, 0.62, 0.6) + glint * vec3(0.09, 0.13, 0.09), under), 1.0);
	}
	COLOR = ring * tint;
}
