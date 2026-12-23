shader_type canvas_item;
render_mode skip_vertex_transform, blend_mul;

#include "res://assets/shaders/depth/depth_view.gdshaderinc"
#include "res://assets/shaders/stone/lamps.gdshaderinc"

uniform vec3 shade : source_color = vec3(0.26, 0.42, 0.46);

void vertex() {
	mat4 to_world = view_to_world(SCREEN_MATRIX, CANVAS_MATRIX);
	view_world = (to_world * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
	view_center = (to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	view_scale = vec2(length(to_world[0].xy), length(to_world[1].xy));
	VERTEX = view_world;
}

void fragment() {
	vec2 p = world_pixel(view_center + view_offset(FRAGCOORD, SCREEN_PIXEL_SIZE));
	float lit = 0.0;
	for (int i = 0; i < lamps.length(); i++) {
		if (lamps[i].w == 0.0) {
			break;
		}
		lit += lamp_on(p, lamps[i]);
	}
	COLOR = vec4(mix(shade, vec3(1.0), min(lit, 1.0)), 1.0);
}
