shader_type canvas_item;

#include "res://assets/shaders/loom/loom.gdshaderinc"

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 c = floor(place / cell) - vec2(0.0, floor(wound));
	if (laid(c) < 0.0) {
		discard;
	}
	COLOR = vec4(yarn_at(c), 1.0);
}
