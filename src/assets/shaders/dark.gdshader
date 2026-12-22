shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

uniform vec4 shade : source_color = vec4(0.004, 0.006, 0.01, 1.0);
uniform vec2 light_from = vec2(0.0);
// how far the light reaches, px
uniform float reach = 4000.0;

varying vec2 world;

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	world = (to_world * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
	VERTEX = world;
}

void fragment() {
	float far = distance(floor(world) + 0.5, light_from) / reach;
	COLOR = vec4(shade.rgb, 1.0 - exp(-far * far));
}
