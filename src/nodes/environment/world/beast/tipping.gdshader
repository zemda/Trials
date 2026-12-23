shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float lean = 0.0;

void fragment() {
	vec2 size = 1.0 / SCREEN_PIXEL_SIZE;
	float grown = cos(lean) + size.x / size.y * abs(sin(lean));
	vec2 from = mat2(vec2(cos(lean), -sin(lean)), vec2(sin(lean), cos(lean))) * (SCREEN_UV - 0.5) * size / grown;
	COLOR = vec4(texture(screen, from / size + 0.5).rgb, 1.0);
}
