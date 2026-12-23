shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/herd/fog.gdshaderinc"
#include "res://assets/shaders/herd/lake.gdshaderinc"

uniform float water = 648.0;
// px from the water up to where it ends, and how much of it there is at most
uniform float high = 92.0;
uniform float most = 0.42;
// how much of a sunken sheet of fog lies before the play plane, low and high
const vec2 BEFORE = vec2(0.6, 0.95);
// around the waterline it hides where things end, so many px up and down
const float ENDS = 20.0;

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	vec2 corner = VERTEX * 2.0 - 1.0;
	view_center = (to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 half_view = abs((to_world * vec4(1.0, -1.0, 0.0, 1.0)).xy - view_center);
	world = vec2(view_center.x + corner.x * half_view.x, mix(water - max(high, lake + 16.0), view_center.y + half_view.y, corner.y * 0.5 + 0.5));
	VERTEX = world;
}

void fragment() {
	float up = water - world.y;
	float shape = up > 0.0 ? smoothstep(high, 8.0, up) : smoothstep(-90.0, 0.0, up);
	float noise = shreds(vec2((world.x + land) * 0.9 + TIME * 9.0, world.y * 1.3), TIME * 1.3);
	float veil = most * (1.0 - 0.7 * opened) * shape * clamp(0.55 + noise * 1.1, 0.0, 1.0);
	vec3 color;
	if (lake > 0.0) {
		vec2 at = vec2(world.x - view_center.x, view_center.y - world.y);
		float over = water - view_center.y - lake;
		float share = mix(BEFORE.x, BEFORE.y, smoothstep(100.0, 180.0, lake));
		veil = max(share * sunk(EYE * (1.0 - (over - noise * 9.0) / max(-at.y, 1.0))), 0.94 * exp(-up * up / (ENDS * ENDS)));
		color = lake_at(at, over, TIME);
	} else {
		color = fog_at(view_center.y - world.y, 0.0);
	}
	veil = floor(veil * 28.0 + grain(world)) / 28.0;
	COLOR = vec4(color, veil);
}
