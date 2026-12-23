shader_type canvas_item;
render_mode skip_vertex_transform, blend_add;

#include "res://assets/shaders/herd/fog.gdshaderinc"

// world y of the water at the play plane
uniform float water = 648.0;
// x of the view from which on there is open water, and all of it
uniform vec2 opens = vec2(1500.0, 2100.0);
uniform float shine = 0.6;

varying flat float open;

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	vec2 a = (to_world * vec4(-1.0, -1.0, 0.0, 1.0)).xy;
	vec2 b = (to_world * vec4(1.0, 1.0, 0.0, 1.0)).xy;
	view_center = (a + b) * 0.5;
	open = smoothstep(opens.x, opens.y, view_center.x);
	vec2 from = vec2(min(a.x, b.x), mix(view_center.y, water, 0.55));
	vec2 to = max(a, b);
	world = open > 0.0 ? mix(from, to, VERTEX) : from;
	VERTEX = world;
}

void fragment() {
	vec2 at = floor(vec2(world.x - view_center.x, view_center.y - world.y)) + 0.5;
	float size = at.y / (view_center.y - water);
	vec2 there = vec2(view_center.x + at.x / size, EYE * (1.0 / size - 1.0));
	float swell = texture(fog_noise, vec2(there.x * 0.0052 + TIME * 0.009, there.y * 0.055 - TIME * 0.045)).r;
	float chop = texture(fog_noise, vec2(there.x * 0.017 - TIME * 0.014, there.y * 0.16 + TIME * 0.03)).r;
	float crest = smoothstep(0.55, 0.72, swell * 0.5 + chop * 0.5);
	vec3 color = fog_at(mix(6.0, 60.0, chop), 0.0) * crest * smoothstep(0.55, 1.05, size) * shine * open;
	COLOR = vec4((floor(color * 72.0 + grain(at + 90.0) * 0.8) + 0.1) / 72.0, 1.0);
}
