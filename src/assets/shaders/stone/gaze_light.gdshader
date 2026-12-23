shader_type canvas_item;
render_mode skip_vertex_transform, blend_mul;

#include "res://assets/shaders/depth/depth_view.gdshaderinc"

uniform vec2 eyes;
// from -1 to 1 while he turns
uniform float side = 1.0;
uniform vec3 shade : source_color = vec3(0.3, 0.42, 0.5);
// px its edge is wide
uniform float soft = 46.0;
// how far the edge leans forward above and below him
uniform float lean = 0.24;
// px after which his light is spent, and what is left of it there
uniform vec2 spent = vec2(560.0, 0.62);
// blocks are drawn over it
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

void fragment() {
	vec2 p = world_pixel(view_center + view_offset(FRAGCOORD, SCREEN_PIXEL_SIZE));
	ivec2 cell = ivec2(floor((p - grid_origin) / cell_size));
	if (all(greaterThanEqual(cell, ivec2(0))) && all(lessThan(cell, textureSize(solid_mask, 0))) && texelFetch(solid_mask, cell, 0).r > 0.5) {
		discard;
	}
	vec2 away = p - eyes;
	float lit = smoothstep(-soft, soft, away.x * side - abs(away.y) * lean * abs(side) + soft * 0.5);
	if (lit > 0.0) {
		lit *= mix(1.0, spent.y, smoothstep(0.0, spent.x, length(away)));
	}
	COLOR = vec4(mix(shade, vec3(1.0), lit), 1.0);
}
