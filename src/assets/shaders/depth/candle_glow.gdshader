shader_type canvas_item;
render_mode unshaded;

#include "res://assets/shaders/depth/candle.gdshaderinc"

uniform float flicker = 0.07;
uniform float seed = 0.0;

void vertex() {
	COLOR.rgb *= burns(TIME + seed, flicker);
}
