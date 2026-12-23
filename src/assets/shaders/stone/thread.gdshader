shader_type canvas_item;
render_mode unshaded;

#include "res://assets/shaders/stone/lamps.gdshaderinc"

uniform vec3 cord : source_color = vec3(0.70, 0.67, 0.55);
// how much of it can be made out in the dark
uniform float there : hint_range(0.0, 1.0) = 0.2;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float lit = there;
	for (int i = 0; i < lamps.length(); i++) {
		if (lamps[i].w == 0.0) {
			break;
		}
		lit += lamp_on(at, lamps[i]);
	}
	COLOR = vec4(cord, COLOR.a * min(lit, 1.0));
}
