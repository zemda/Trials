shader_type canvas_item;
render_mode blend_premul_alpha;

#include "res://assets/shaders/stone/gaze_on_sheet.gdshaderinc"

uniform sampler2D dust : repeat_enable, filter_linear;
uniform vec3 tone : source_color = vec3(0.38, 0.50, 0.68);

varying vec2 on_sheet;

void vertex() {
	on_sheet = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float slow = texture(dust, on_sheet / vec2(210.0, 330.0) + vec2(TIME * 0.006, TIME * -0.004)).r;
	float fine = texture(dust, on_sheet / vec2(74.0, 96.0) + vec2(TIME * -0.009, TIME * 0.013)).r;
	float lit = texture(TEXTURE, UV).r * (0.7 + 0.36 * slow + 0.24 * fine);
	COLOR = vec4(tone * lit * mix(shade * lit * 1.35, vec3(1.0), looked_at(on_sheet)), 0.0);
}
