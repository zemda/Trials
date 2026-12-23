shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/herd/fog.gdshaderinc"
#include "res://assets/shaders/herd/lake.gdshaderinc"

// world y of the water at the play plane
uniform float water = 648.0;
// a light behind the clouds, from the middle of the view
uniform vec2 moon = vec2(150.0, 118.0);
uniform float moon_reach = 240.0;
// torn clouds high above
uniform float clouds = 0.0;
// white water on the waves
uniform float swell = 0.0;
uniform vec3 moon_color : source_color = vec3(0.35, 0.42, 0.43);
// 1 and the far edge of the water is lost in the fog
uniform float melts = 0.0;
uniform float melts_from = -100000.0;
// a clear night: the moon px from the middle to the rim, 0 none
uniform sampler2D moon_face : source_color, filter_linear, repeat_disable;
uniform float moon_size = 0.0;
uniform sampler2D stars : source_color, filter_nearest, repeat_enable;
const vec2 STARS = vec2(827.0, 264.0);
const vec3 MOON = vec3(0.76, 0.82, 0.85);

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	world = (to_world * vec4(VERTEX * 2.0 - 1.0, 0.0, 1.0)).xy;
	view_center = (to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	VERTEX = world;
}

// a bank of fog with a torn upper edge, near ones pass faster
float bank(vec2 at, float near, float top, float high, float time) {
	float x = at.x + (view_center.x + land) * near;
	float edge = texture(fog_noise, vec2(x * 0.0021 / (0.4 + near) + time * 0.003, near * 3.7)).r;
	float torn = texture(fog_noise, vec2(x * 0.009 / (0.4 + near) + time * 0.008, at.y * 0.016 + near)).r;
	return smoothstep(-10.0, 22.0, top + (edge - 0.5) * high + (torn - 0.5) * 26.0 - at.y);
}

vec3 air_at(vec2 at, float dots, float time) {
	float noise = shreds(at * vec2(1.0, 1.4) + vec2((view_center.x + land) * 0.05, 0.0), time);
	vec3 color = fog_at(at.y, noise * 26.0 + dots * 5.0);
	if (clouds > 0.0) {
		float torn = shreds(vec2(at.x + (view_center.x + land) * 0.03 + time * gale, at.y * 2.6) * 0.62, time * 0.5);
		color *= 1.0 + clouds * smoothstep(-0.12, 0.34, torn) * smoothstep(30.0, 150.0, at.y);
	}
	float halo = smoothstep(moon_reach, 0.0, length((at - moon) * vec2(1.0, 1.25)));
	color += moon_color * halo * halo * (0.6 + 0.5 * noise);
	if (scud > 0.0) {
		color = mix(color, fog_at(SCUD, 0.0), scud_at(at, time));
	}
	color = mix(color, fog_at(6.0, 0.0), 0.5 * bank(at, 0.08, 34.0, 60.0, time));
	return mix(color, fog_at(-26.0, 0.0), 0.6 * bank(at, 0.17, 14.0, 44.0, time));
}

// crests run at the eye and break where they are steep
float white_water(vec2 at, float line, float time) {
	float size = clamp(at.y / line, 0.05, 1.6);
	vec2 there = vec2(view_center.x + land + at.x / size, EYE * (1.0 / size - 1.0));
	float crest = texture(fog_noise, vec2(there.x * 0.0013 + time * 0.012, there.y * 0.0062 + time * 0.021)).r;
	float torn = texture(fog_noise, vec2(there.x * 0.0083 + time * 0.03, there.y * 0.031)).r;
	return smoothstep(0.60, 0.74, crest) * smoothstep(0.46, 0.66, torn) * exp(-max(there.y, 0.0) / (thick * 2.6));
}

vec3 night_at(vec2 at, float dots, float time) {
	vec3 color = fog_at(at.y, dots * 4.0);
	float torn = shreds(vec2(at.x + view_center.x * 0.02, at.y * 3.4) * 0.5, time * 0.4);
	float cloud = clouds * smoothstep(0.0, 0.5, torn) * smoothstep(8.0, 60.0, at.y);
	vec4 star = texture(stars, vec2(at.x / STARS.x + 0.5, -at.y / STARS.y));
	color += star.rgb * star.a * starlight * smoothstep(6.0, 70.0, at.y) * (1.0 - cloud);
	float away = length(at - moon_at);
	float halo = 0.34 * exp(-max(away - moon_size, 0.0) / 11.0) + 0.13 * exp(-away / 90.0);
	vec2 face = (at - moon_at) * vec2(0.5, -0.5) / moon_size + 0.5;
	if (moon_size > 0.0 && away < moon_size + 2.0) {
		vec4 paint = texture(moon_face, face);
		color = mix(color, paint.rgb * MOON, paint.a * (1.0 - cloud * 0.55));
		halo *= 1.0 - 0.85 * paint.a;
	}
	return color + moonlight * (halo * (1.0 + cloud) + cloud * 0.05 + cloud * 0.5 * exp(-away / 60.0));
}

// 0 to 1, the hole grows from the moon and leaves shreds
float hole_at(vec2 at, float time) {
	float ragged = shreds(vec2(at.x + view_center.x * 0.05, at.y * 2.2) * 0.6, time * 0.5);
	float away = length((at - moon_at) * vec2(0.55, 1.0));
	return smoothstep(0.0, 70.0, opened * 560.0 - away + ragged * 260.0 * sqrt(opened)) * smoothstep(4.0, 44.0, at.y + ragged * 40.0);
}

// the moon on the waves, every line of the water for itself
vec3 glitter_at(vec2 at, float line, float time) {
	float size = max(at.y / line, 0.16);
	float strip = at.y < line * 0.6 ? floor(at.y * 0.5) : floor(at.y) + 300.0;
	float wave = texture(fog_noise, vec2((view_center.x + at.x / size) * 0.0072 + strip * 0.317, strip * 0.137 + time * 0.045)).r;
	float column = (at.x - moon_at.x) / (20.0 - at.y * 0.44);
	column = exp(-column * column);
	return moonlight * column * smoothstep(0.66, 0.8, wave + column * 0.2) * smoothstep(0.0, 34.0, -at.y);
}

void fragment() {
	vec2 at = vec2(world.x - view_center.x, view_center.y - world.y);
	vec2 fine = at;
	at = floor(at) + 0.5;
	float dots = grain(at + 400.0);
	float line = view_center.y - water;
	vec3 color;
	if (lake > 0.0) {
		float edge = 1.0 + 8.0 * (texture(fog_noise, vec2((at.x + view_center.x * 0.05) * 0.0032 + TIME * 0.001, 0.3)).r - 0.5);
		float high = -line - lake;
		if (at.y > edge) {
			color = night_at(fine, dots, TIME);
		} else {
			color = lake_at(fine, high, TIME);
			float way = EYE * (line / min(at.y, -1.0) - max(high / max(-at.y, 1.0), 1.0));
			if (way < lake_thick * 5.0) {
				color = mix(water_at(at, line, TIME, dots), color, sunk(way));
			}
		}
	} else if (at.y > 0.0) {
		color = air_at(at, dots, TIME);
		if (opened > 0.0) {
			float hole = hole_at(at, TIME);
			color = mix(color, night_at(fine, dots, TIME), hole) + moonlight * hole * (1.0 - hole) * 0.22;
		}
	} else {
		color = water_at(at, line, TIME, dots);
		if (swell > 0.0) {
			color += fog_at(4.0, 0.0) * swell * white_water(at, line, TIME);
		}
		if (opened > 0.0) {
			color += glitter_at(at, line, TIME) * 0.62 * opened;
		}
		if (melts > 0.0) {
			color = mix(color, air_at(vec2(at.x, 0.5), dots, TIME), melts * smoothstep(melts_from - 160.0, melts_from, view_center.x) * smoothstep(-64.0, 0.0, at.y));
		}
	}
	color = (floor(color * 72.0 + dots * 0.8) + 0.2) / 72.0;
	COLOR = vec4(color, 1.0);
}
