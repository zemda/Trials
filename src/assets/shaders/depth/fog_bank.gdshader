shader_type canvas_item;
render_mode unshaded;

uniform sampler2D clouds : filter_linear, repeat_enable;
uniform vec4 color : source_color = vec4(0.5, 0.6, 0.57, 1.0);
uniform float most : hint_range(0.0, 1.0) = 0.6;
uniform vec2 drift = vec2(0.006, 0.0);
uniform vec2 grain = vec2(1.0, 0.5);
// texels, it is drawn in whole ones like the land
uniform vec2 size = vec2(700.0, 160.0);

void fragment() {
	vec2 at = (floor(UV * size) + 0.5) / size;
	float bank = texture(clouds, at * grain + drift * TIME).r * 0.62 + texture(clouds, at * grain * 2.3 - drift * 1.7 * TIME).r * 0.38;
	float edge = sin(at.y * PI);
	COLOR = vec4(color.rgb, floor(most * edge * edge * smoothstep(0.32, 0.72, bank) * 24.0 + 0.5) / 24.0);
}
