shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/herd/fog.gdshaderinc"

// world y of the water at the play plane
uniform float water = 648.0;
// a light behind the clouds, from the middle of the view
uniform vec2 moon = vec2(150.0, 118.0);
uniform float moon_reach = 240.0;
// torn clouds high above
uniform float clouds = 0.0;
uniform vec3 moon_color : source_color = vec3(0.35, 0.42, 0.43);
// 1 and the far edge of the water is lost in the fog
uniform float melts = 0.0;
uniform float melts_from = -100000.0;

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	world = (to_world * vec4(VERTEX * 2.0 - 1.0, 0.0, 1.0)).xy;
	view_center = (to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	VERTEX = world;
}

// a bank of fog with a torn upper edge, near ones pass faster
float bank(vec2 at, float near, float top, float high, float time) {
	float x = at.x + view_center.x * near;
	float edge = texture(fog_noise, vec2(x * 0.0021 / (0.4 + near) + time * 0.003, near * 3.7)).r;
	float torn = texture(fog_noise, vec2(x * 0.009 / (0.4 + near) + time * 0.008, at.y * 0.016 + near)).r;
	return smoothstep(-10.0, 22.0, top + (edge - 0.5) * high + (torn - 0.5) * 26.0 - at.y);
}

vec3 air_at(vec2 at, float dots, float time) {
	float noise = shreds(at * vec2(1.0, 1.4) + vec2(view_center.x * 0.05, 0.0), time);
	vec3 color = fog_at(at.y, noise * 26.0 + dots * 5.0);
	if (clouds > 0.0) {
		float torn = shreds(vec2(at.x + view_center.x * 0.03, at.y * 2.6) * 0.62, time * 0.5);
		color *= 1.0 + clouds * smoothstep(-0.12, 0.34, torn) * smoothstep(30.0, 150.0, at.y);
	}
	float halo = smoothstep(moon_reach, 0.0, length((at - moon) * vec2(1.0, 1.25)));
	color += moon_color * halo * halo * (0.6 + 0.5 * noise);
	color = mix(color, fog_at(6.0, 0.0), 0.5 * bank(at, 0.08, 34.0, 60.0, time));
	return mix(color, fog_at(-26.0, 0.0), 0.6 * bank(at, 0.17, 14.0, 44.0, time));
}

void fragment() {
	vec2 at = vec2(world.x - view_center.x, view_center.y - world.y);
	at = floor(at) + 0.5;
	float dots = grain(at + 400.0);
	float line = view_center.y - water;
	vec3 color;
	if (at.y > 0.0) {
		color = air_at(at, dots, TIME);
	} else {
		color = water_at(at, line, TIME, dots);
		if (melts > 0.0) {
			color = mix(color, air_at(vec2(at.x, 0.5), dots, TIME), melts * smoothstep(melts_from - 160.0, melts_from, view_center.x) * smoothstep(-64.0, 0.0, at.y));
		}
	}
	color = (floor(color * 72.0 + dots * 0.8) + 0.2) / 72.0;
	COLOR = vec4(color, 1.0);
}
