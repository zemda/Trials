shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

uniform vec4 shade : source_color = vec4(0.004, 0.006, 0.01, 1.0);
// same scale as the dark, 3000 is wide open and 0.2 shut
uniform float reach = 3000.0;

void vertex() {
	VERTEX = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
}

void fragment() {
	float open = clamp(log(reach / 0.2) / log(3000.0 / 0.2), 0.0, 1.0);
	vec2 from_middle = SCREEN_UV - 0.5;
	float edge = open * open * 0.8 * (1.0 - 1.2 * from_middle.x * from_middle.x);
	COLOR = vec4(shade.rgb, smoothstep(edge - 0.015, edge + 0.001, abs(from_middle.y)) * step(open, 0.999));
}
