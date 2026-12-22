shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

// 1 while the world stands still
uniform float hush : hint_range(0.0, 1.0) = 0.0;
uniform vec4 shade : source_color = vec4(0.008, 0.016, 0.02, 0.9);
// the pool of light that stays around the player, px
uniform vec2 light_from = vec2(0.0);
uniform float light_inner = 24.0;
uniform float light_outer = 230.0;
uniform float in_light : hint_range(0.0, 1.0) = 0.3;
// a ring that runs out from the feet when time starts
uniform vec2 ring_from = vec2(0.0);
uniform float ring_radius = 0.0;
uniform float ring_light : hint_range(0.0, 1.0) = 0.0;

varying vec2 world;

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	world = (to_world * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
	VERTEX = world;
}

void fragment() {
	vec2 at = floor(world) + 0.5;
	float rim = smoothstep(light_inner, light_outer, distance(at, light_from));
	float dark = hush * shade.a * mix(in_light, 1.0, rim);
	float ring = ring_light * (1.0 - smoothstep(0.0, 5.0, abs(distance(at, ring_from) - ring_radius)));
	COLOR = vec4(mix(shade.rgb, vec3(0.85, 0.95, 0.95), ring), max(dark, ring));
}
