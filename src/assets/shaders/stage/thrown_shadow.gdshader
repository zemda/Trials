shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	vec2 wide = SCREEN_PIXEL_SIZE * 1.3;
	float cover = textureLod(screen_texture, SCREEN_UV, 0.0).a * 0.28;
	cover += textureLod(screen_texture, SCREEN_UV + wide * vec2(1.0, 0.4), 0.0).a * 0.18;
	cover += textureLod(screen_texture, SCREEN_UV + wide * vec2(-1.0, -0.4), 0.0).a * 0.18;
	cover += textureLod(screen_texture, SCREEN_UV + wide * vec2(-0.4, 1.0), 0.0).a * 0.18;
	cover += textureLod(screen_texture, SCREEN_UV + wide * vec2(0.4, -1.0), 0.0).a * 0.18;
	COLOR = vec4(COLOR.rgb, COLOR.a * cover);
}
