shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://assets/shaders/depth/coil_hide.gdshaderinc"

void fragment() {
	vec4 own = tone(texture(TEXTURE, UV).r);
	if (own.a < 0.5) {
		discard;
	}
	vec2 texel = floor(UV / TEXTURE_PIXEL_SIZE);
	COLOR = vec4(hide(own.rgb, texture(thin, UV).rg, texel, FRAGCOORD.xy - texel), 1.0);
}
