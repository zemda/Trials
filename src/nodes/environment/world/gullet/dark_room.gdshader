shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

uniform vec4 shade : source_color = vec4(0.004, 0.006, 0.01, 1.0);
// the dark part of the world, px
uniform vec2 room_from = vec2(0.0);
uniform vec2 room_to = vec2(0.0);
// left out at its lower left
uniform vec2 room_cut = vec2(0.0);
uniform float edge = 32.0;
// how far the dark reaches past the room before it has gone
uniform float spread = 0.0;
// how far in from its left and right end it is black
uniform float side = 32.0;
// how far the dark has closed around him, 0 to 1
uniform float dark = 1.0;
uniform vec2 light_from = vec2(0.0);
uniform float reach = 48.0;
// what a beat lights, 0 to 1, everywhere
uniform float beat_light = 0.0;
// one run of light from where something struck
uniform vec2 struck_at = vec2(0.0);
uniform float struck_front = 0.0;
uniform float struck_light = 0.0;

varying vec2 world;

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	world = (to_world * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
	VERTEX = world;
}

void fragment() {
	vec2 at = floor(world) + 0.5;
	vec2 depth = min(at - room_from, room_to - at);
	float past_cut = max(smoothstep(0.0, side, at.x - room_from.x - room_cut.x), (room_to.y - room_cut.y - at.y) / edge);
	float inside = min(smoothstep(0.0, side, depth.x), clamp(min(depth.y / edge, past_cut), 0.0, 1.0));
	if (spread > 0.0) {
		inside = 1.0 - smoothstep(spread * 0.7, spread, length(max(-depth, vec2(0.0))));
	}
	float near = 1.0 - smoothstep(reach * 0.6, reach * 1.3, distance(at, light_from));
	float struck = struck_light * (1.0 - smoothstep(struck_front - 24.0, struck_front, distance(at, struck_at)));
	float lit = max(near, max(beat_light, struck));
	COLOR = vec4(shade.rgb, dark * inside * (1.0 - lit));
}
