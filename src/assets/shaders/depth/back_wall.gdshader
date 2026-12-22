shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

#include "res://assets/shaders/depth/depth_view.gdshaderinc"

uniform sampler2D wall_mask : filter_linear;
uniform sampler2D wall_tex : filter_nearest, repeat_enable;
// grey is neutral, darker breaks the wall open first, lighter holds it longer
uniform sampler2D erosion : filter_nearest, repeat_enable, hint_default_black;
uniform vec2 grid_origin;
uniform float cell_size = 16.0;
uniform float wall_scale = 0.88;
uniform float ragged = 0.35;
uniform vec3 fog_color : source_color = vec3(0.1, 0.094, 0.19);
uniform float fog = 0.35;
uniform float brightness = 0.62;
uniform vec3 rim_color : source_color = vec3(0.13, 0.125, 0.23);
uniform float contact_shadow = 0.45;
uniform vec2 light_pos = vec2(1e9);
uniform float light_radius = 110.0;
uniform float light_depth = 60.0;
uniform vec3 light_color : source_color = vec3(0.09, 0.085, 0.13);

void vertex() {
	mat4 to_world = view_to_world(SCREEN_MATRIX, CANVAS_MATRIX);
	VERTEX = (to_world * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
	view_world = upright(VERTEX);
	view_center = upright((to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy);
	view_scale = vec2(length(to_world[0].xy), length(to_world[1].xy));
}

float raw_cover(vec2 w) {
	vec2 size = vec2(textureSize(wall_mask, 0));
	return texture(wall_mask, (w - grid_origin) / cell_size / size).r;
}

float cover(vec2 w) {
	float n = texelFetch(erosion, ivec2(mod(w, vec2(textureSize(erosion, 0)))), 0).r;
	return raw_cover(w) + (n - 0.5) * ragged * 2.0;
}

void fragment() {
	vec2 o = view_offset(FRAGCOORD, SCREEN_PIXEL_SIZE);
	vec2 w = world_pixel(view_center + o / wall_scale);
	float here = cover(w);
	if (here < 0.5) {
		discard;
	}
	vec3 wall = texelFetch(wall_tex, ivec2(mod(w, vec2(textureSize(wall_tex, 0)))), 0).rgb;
	float shade = smoothstep(0.9, 1.0, raw_cover(w));
	wall *= 1.0 - contact_shadow * shade;
	wall = mix(wall * brightness, fog_color, fog);
	if (cover(w + vec2(0.0, -1.0)) < 0.5 || cover(w + vec2(-1.0, 0.0)) < 0.5) {
		wall = rim_color;
	}
	float near = 1.0 - smoothstep(0.0, light_radius, length(vec3(light_pos - w, light_depth)));
	wall += light_color * floor(near * 3.0) / 2.0;
	COLOR = vec4(wall, 1.0);
}
