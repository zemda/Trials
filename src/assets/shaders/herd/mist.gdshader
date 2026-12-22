shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/herd/fog.gdshaderinc"

uniform float water = 648.0;
// px from the water up to where it ends, and how much of it there is at most
uniform float high = 92.0;
uniform float most = 0.42;

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	vec2 corner = VERTEX * 2.0 - 1.0;
	view_center = (to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 half_view = abs((to_world * vec4(1.0, -1.0, 0.0, 1.0)).xy - view_center);
	world = vec2(view_center.x + corner.x * half_view.x, mix(water - high, view_center.y + half_view.y, corner.y * 0.5 + 0.5));
	VERTEX = world;
}

void fragment() {
	float up = water - world.y;
	float shape = up > 0.0 ? smoothstep(high, 8.0, up) : smoothstep(-90.0, 0.0, up);
	float noise = shreds(vec2(world.x * 0.9 + TIME * 9.0, world.y * 1.3), TIME * 1.3);
	float veil = most * shape * clamp(0.55 + noise * 1.1, 0.0, 1.0);
	veil = floor(veil * 28.0 + grain(world)) / 28.0;
	COLOR = vec4(fog_at(view_center.y - world.y, 0.0), veil);
}
