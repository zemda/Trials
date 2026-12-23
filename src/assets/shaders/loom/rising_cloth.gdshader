shader_type canvas_item;

#include "res://assets/shaders/loom/loom.gdshaderinc"

uniform float head = 20.0;
uniform vec3 warp : source_color = vec3(0.27, 0.24, 0.30);
uniform vec3 weft : source_color = vec3(0.60, 0.54, 0.46);
uniform float shed = 0.0;
const float APART = 4.0;

void vertex() {
	place = VERTEX - vec2(0.0, head);
}

void fragment() {
	vec2 c = floor(place / cell);
	float over = c.y < 0.0 ? -1.0 : laid(c);
	if (over < 0.0) {
		float thread = floor(c.x / APART);
		float front = 1.0 - 0.45 * abs(mod(thread, 2.0) - shed);
		COLOR = vec4(warp * front * (0.7 + 0.3 * hash(thread)), step(mod(c.x, APART), 0.5));
	} else {
		COLOR = vec4(over < 2.0 ? weft : yarn_at(c) * (1.0 + exp(-over * 0.03)), 1.0);
	}
}
