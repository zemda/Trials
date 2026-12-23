shader_type canvas_item;

#include "res://assets/shaders/depth/over_vat.gdshaderinc"

// texels its lower end swings to either side
instance uniform float sway = 0.0;
// the same for a pull of air that soon dies down
instance uniform float gust = 0.0;
instance uniform float tone = 1.0;

varying vec2 texel;
varying flat float own;

void vertex() {
	own = dot(MODEL_MATRIX[3].xy, vec2(0.031, 0.017));
	texel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float swing = UV.y * (sway * sqrt(UV.y) * sin(TIME * 0.8 + own - UV.y * 1.1) + gust * sin(TIME * 4.2 + own - UV.y * 2.6));
	vec4 paint = textureLod(TEXTURE, UV - vec2(floor(swing + 0.5) * TEXTURE_PIXEL_SIZE.x, 0.0), 0.0);
	if (paint.a < 0.5) {
		discard;
	}
	COLOR = vec4(over_vat(paint, floor(texel) + 0.5, tone), 1.0);
}
