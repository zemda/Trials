shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://assets/shaders/depth/beat_light.gdshaderinc"

uniform sampler2D thin : filter_nearest, repeat_disable, hint_default_black;

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	if (own.a < 0.5) {
		discard;
	}
	COLOR = vec4(lit_from_behind(own.rgb, texture(thin, UV).r, UV / TEXTURE_PIXEL_SIZE), 1.0);
}
