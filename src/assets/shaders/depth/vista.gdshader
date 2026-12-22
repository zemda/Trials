shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

#include "res://assets/shaders/depth/depth_view.gdshaderinc"

// the planes from the nearest to the farthest, shift is where the view centre lies on each
uniform sampler2D plane_0 : filter_nearest, repeat_disable, hint_default_transparent;
uniform sampler2D plane_1 : filter_nearest, repeat_disable, hint_default_transparent;
uniform sampler2D plane_2 : filter_nearest, repeat_disable, hint_default_transparent;
uniform sampler2D plane_3 : filter_nearest, repeat_disable, hint_default_transparent;
uniform sampler2D plane_4 : filter_nearest, repeat_disable, hint_default_transparent;
uniform vec2 shift_0;
uniform vec2 shift_1;
uniform vec2 shift_2;
uniform vec2 shift_3;
uniform vec2 shift_4;
uniform vec4 region = vec4(-1e6, -1e6, 1e6, 1e6);
uniform sampler2D solid_mask : filter_nearest;
uniform vec2 grid_origin;
uniform float cell_size = 16.0;

void vertex() {
	mat4 to_world = view_to_world(SCREEN_MATRIX, CANVAS_MATRIX);
	view_world = (to_world * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
	view_center = (to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	view_scale = vec2(length(to_world[0].xy), length(to_world[1].xy));
	VERTEX = view_world;
}

vec4 seen(sampler2D plane, vec2 shift, vec2 o, vec2 pixel) {
	ivec2 at = ivec2(floor(floor(shift / pixel + 0.5) * pixel + o));
	ivec2 size = textureSize(plane, 0);
	return any(lessThan(at, ivec2(0))) || any(greaterThanEqual(at, size)) ? vec4(0.0) : texelFetch(plane, at, 0);
}

void fragment() {
	vec2 o = view_offset(FRAGCOORD, SCREEN_PIXEL_SIZE);
	vec2 p = view_center + o;
	ivec2 cell = ivec2(floor((p - grid_origin) / cell_size));
	bool covered = all(greaterThanEqual(cell, ivec2(0))) && all(lessThan(cell, textureSize(solid_mask, 0))) && texelFetch(solid_mask, cell, 0).r > 0.5;
	if (covered || any(lessThan(p, region.xy)) || any(greaterThan(p, region.zw))) {
		discard;
	}
	vec2 pixel = view_scale * 2.0 * SCREEN_PIXEL_SIZE;
	vec4 color = seen(plane_0, shift_0, o, pixel);
	if (color.a < 0.5) {
		color = seen(plane_1, shift_1, o, pixel);
	}
	if (color.a < 0.5) {
		color = seen(plane_2, shift_2, o, pixel);
	}
	if (color.a < 0.5) {
		color = seen(plane_3, shift_3, o, pixel);
	}
	if (color.a < 0.5) {
		color = seen(plane_4, shift_4, o, pixel);
	}
	if (color.a < 0.5) {
		discard;
	}
	COLOR = vec4(color.rgb, 1.0);
}
