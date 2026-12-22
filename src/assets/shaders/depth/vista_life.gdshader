shader_type canvas_item;

#include "res://assets/shaders/depth/vista_plane.gdshaderinc"

// 1 has taken the last texel away
instance uniform float gone : hint_range(0.0, 1.0) = 0.0;

varying vec2 texel;

void vertex() {
	texel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	if (COLOR.a < 0.3 || dither(floor(texel)) < gone) {
		discard;
	}
	COLOR = vec4(COLOR.a < 0.9 ? COLOR.rgb * daylight : placed(COLOR.rgb, floor(texel) + 0.5, depth_of(near_scale), false), 1.0);
}
