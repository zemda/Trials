shader_type canvas_item;
render_mode skip_vertex_transform, blend_add;

#include "res://assets/shaders/herd/fog.gdshaderinc"
#include "res://assets/shaders/herd/street.gdshaderinc"

uniform float water = 648.0;
// px of water over the stones, px from the stones up to a flame
uniform float deep = 110.0;
uniform float flame = 58.0;
uniform float eye = 0.0;
uniform vec3 deep_color : source_color = vec3(0.14, 0.42, 0.3);
uniform vec3 flame_color : source_color = vec3(1.0, 0.74, 0.36);
uniform float stones = 1.05;
uniform float halo = 0.42;
uniform float haze = 0.42;
// world y from which and down to which it is drawn
instance uniform vec2 between = vec2(300.0, 1.0e4);

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	view_center = (to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 half_view = abs((to_world * vec4(1.0, -1.0, 0.0, 1.0)).xy - view_center);
	world = vec2(view_center.x + (VERTEX.x * 2.0 - 1.0) * half_view.x, mix(between.x, min(between.y, view_center.y + half_view.y), VERTEX.y));
	VERTEX = world;
}

vec3 stones_at(vec2 at, float high, float time) {
	float size = at.y / (high + deep);
	vec2 there = vec2(view_center.x + at.x / size, EYE * (1.0 / size - 1.0) + eye);
	there.x += (sin(there.y * 0.061 + time * 1.1) + sin(there.y * 0.023 - time * 0.7 + there.x * 0.01)) * 3.0;
	float pool = 0.0;
	for (int kerb = 0; kerb < 2; kerb++) {
		vec2 lamp = street_lamp(there.x, kerb);
		float away = 1.0 + (lamp.x * lamp.x + pow(there.y - street_kerbs[kerb], 2.0)) / 9500.0;
		pool += lamp.y / (away * away);
	}
	// no course is straight, no two stones are of one width
	float line = there.y / 21.0 + sin(there.x * 0.027) * 0.3 + sin(there.x * 0.071 + 2.0) * 0.12;
	float course = floor(line);
	float along = there.x / mix(13.0, 21.0, grain(vec2(course, 7.0))) + 9.0 * grain(vec2(course, 3.0));
	vec2 rim = abs(vec2(fract(along), fract(line)) - 0.5);
	float round_off = length(max(rim - 0.16, 0.0)) / 0.36;
	float face = smoothstep(1.05, 0.3, round_off) * (0.3 + 0.75 * grain(vec2(floor(along), course) + 91.0));
	float silt = texture(fog_noise, there * vec2(0.0034, 0.0052)).r;
	face = mix(face, 0.24, max(smoothstep(0.46, 0.62, silt), smoothstep(0.76, 0.62, size)));
	float waves = 0.6 + 1.3 * street_waves(there * vec2(0.8, 1.1), time);
	return mix(deep_color, street_color, smoothstep(0.1, 1.0, pool)) * (pool * face * waves * stones);
}

void fragment() {
	vec2 at = floor(world - view_center) + 0.5;
	float high = water - view_center.y;
	float dots = grain(at + 400.0);
	vec3 light = at.y > 6.0 ? stones_at(at, high, TIME) : vec3(0.0);
	for (int kerb = 0; kerb < 2; kerb++) {
		float size = EYE / (EYE + street_kerbs[kerb] - eye);
		vec2 lamp = street_lamp(view_center.x + at.x / size, kerb);
		float down = at.y / size;
		if (down > high) {
			float away = length(vec2(lamp.x, down - high - deep + flame));
			light += mix(mix(flame_color, street_color, smoothstep(4.0, 34.0, away)), deep_color, 0.6 * smoothstep(16.0, 84.0, away)) * (lamp.y * halo * (exp(-away / 17.0) * 0.95 + exp(-away / 48.0) * 0.6));
		} else {
			// it comes up through the surface and stands in the fog
			float over = high - down;
			float way = lamp.x / (over + 52.0);
			float torn = texture(fog_noise, vec2(way * 0.42 + (view_center.x + at.x / size - lamp.x) * 0.37, TIME * 0.013)).r;
			float mist = 0.75 + 0.6 * shreds(vec2(world.x, world.y * 1.3), TIME);
			light += mix(street_color, deep_color, 0.45) * (lamp.y * haze * exp(-way * way * 5.0) * exp(-over / 95.0) * smoothstep(0.2, 0.75, torn) * mist);
		}
	}
	COLOR = vec4(floor(light * 72.0 + dots * 0.9) / 72.0, 1.0);
}
